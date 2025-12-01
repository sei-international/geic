function [M_reg_conc,M_sec_conc] = get_reg_sec_conc(MRIO_name,num_reg,num_sec,year,FAO_ItemCode,country_codes,regional_concordance,commodity_concordance)
% 25/04/23
% Inputs
%{
MRIO_name - string; name of chosen MRIO

num_reg - 1x1 double; number of regions in MRIO
num_sec - 1x1 double; number of sectors in MRIO

year          - 1x1 double; chosen year
FAO_ItemCode  - 1x1 double; FAO item code for given commodity
country_codes - num_countries x 1 double; codes of countries involved in
                production and trade of the given commodity (output by 
                get_re_export_matrix)

% Optional inputs
regional_concordance  - table; table of regional concordances
commodity_concordance - table; table of commodity concordances
%}

% Outputs
%{
M_reg_conc - num_country x num_reg double; regional concordance matrix:
             ij-th entry is 1 if country i belongs to region j and 0
             otherwise
M_sec_conc - num_prod_sec x num_sec double; sector concordance matrix:
             each row correpsonds to a sector j to which production of the 
             given commodity is associated, and has j-th entry equal to the
             proportion of production associated to this sector.
             For a commodity whose production is linked to a single sector
             j, this is a row vector with j-th entry 1 and all others zero.
%}

    %% Load regional and commodity concordance tables if they are not supplied as inputs
    switch nargin

        case 7
            regional_concordance = readtable('regional_concordance.xlsx','Format','auto');
            commodity_concordance = readtable('commodity_concordance.xlsx','Format','auto');

    end

    %% Create sparse countries to regions concordance matrix
    idx  = ismember(regional_concordance.FAO_code,country_codes) ... % listed in country_codes
            & ismember(regional_concordance.Classification,'Country') ... % is a country (not a region or other)
            & (regional_concordance.Start_year <= year | isnan(regional_concordance.Start_year)) ... % exists for the given year
            & (regional_concordance.End_year >= year | isnan(regional_concordance.End_year));

    if ismember(MRIO_name,'EXIOBASE')
        region_code = regional_concordance.DESIRE_code;  % all region codes
        FAO_code = regional_concordance.FAO_code;        % all FAO codes
        T_rc = table(FAO_code,region_code);
        T_rc = T_rc(idx,:);
    else
        region_code = table2array(regional_concordance(:,{[MRIO_name '_code']})); % all region codes
        FAO_code = regional_concordance.FAO_code;                                 % all FAO codes
        T_rc = table(FAO_code,region_code);
        T_rc = T_rc(idx,:);
    end

    if any(isnan(T_rc.region_code))
        ctr_nan = T_rc.FAO_code(isnan(T_rc.region_code));
        error(['Producing FAO countries with the following FAO codes are not included in the ' MRIO_name ' regional concordance: ' num2str(ctr_nan')])
    end
    
    T_cc = table(country_codes,(1:numel(country_codes))');
    T_cc.Properties.VariableNames = {'FAO_code','row_index'};

    T = join(T_rc,T_cc);

    num_countries = numel(country_codes);
    M_reg_conc = sparse(T.row_index,T.region_code,1,num_countries,num_reg); % #countries x #regions; must specify dimensions otherwise if a country is not listed in the FAO table the matrix may have too few rows

        % Check that each country is concorded to a single region
        max_num_reg = max(sum(M_reg_conc,2));
        min_num_reg = min(sum(M_reg_conc,2));

        if max_num_reg>1 && min_num_reg == 0

            idx = sum(M_reg_conc,2)>1;
            ctry_mult = country_codes(idx);

            idx = sum(full(M_reg_conc),2)==0;
            ctry_0 = country_codes(idx);

            error(['Countries with codes ' num2str(ctry_mult) ' are concorded to more than one region or are duplicated in concordance table, ' ...
                'and countries with codes ' num2str(ctry_0) ' are not concorded to a region.'])
        elseif max_num_reg>1

            idx = sum(M_reg_conc,2)>1;
            ctry_mult = country_codes(idx);

            error(['Countries with codes ' num2str(ctry_mult) ' are concorded to more than one region or are duplicated in concordance table']);

        elseif min_num_reg == 0 

            idx = sum(full(M_reg_conc),2)==0;
            ctry_0 = country_codes(idx);

            error(['Countries with codes ' num2str(ctry_0) ' are not concorded to a region.'])

        end


    %% Create sparse commodity concordance matrix
    i = ismember(commodity_concordance.FAO_ItemCode,FAO_ItemCode); % find row of commodity concordance table corresponding to commodity
    if sum(i)==0
        error(['Commodity with IOTA/FAO code ' num2str(FAO_ItemCode) ' is not included in the commodity concordance table.'])
    end
    
    j = ismember(commodity_concordance.Properties.VariableNames,[MRIO_name '_sector_code']);
    if sum(j)==0
        error([MRIO_name ' commodity concordance is not included in the commodity concordance table.'])
    end

    sec_codes = table2array(commodity_concordance(i,j)); % code(s) of sector(s) to which the given commodity is concorded
    
    if iscell(sec_codes)
        if isempty(sec_codes{:})
            error(['Commodity with IOTA/FAO code ' num2str(FAO_ItemCode) ' is not concorded to a ' MRIO_name ' sector in the commodity concordance table.'])
        end
        sec_codes = str2double(split(sec_codes{:},';'));
    elseif isempty(sec_codes)
        error(['Commodity with IOTA/FAO code ' num2str(FAO_ItemCode) ' is not concorded to a ' MRIO_name ' sector in the commodity concordance table.'])
    end
    
    % factors by which to split commodity across sector(s) to which it is
    % concorded (this is 1 if there is only one sector to which it is concorded)
    j = ismember(commodity_concordance.Properties.VariableNames,[MRIO_name '_sector_factors']);
    sec_factors = table2array(commodity_concordance(i,j));
    if iscell(sec_factors)
        sec_factors = str2double(split(sec_factors{:},';'));
        sec_factors(isnan(sec_factors)) = 1;
    else
        warning([MRIO_name ' sector factors for all commodities are 1'])
        sec_factors(isnan(sec_factors)) = 1;
    end

    if abs(sum(sec_factors)-1)>1e-12
       error(['Sector factors for commodity with IOTA/FAO code ' num2str(FAO_ItemCode) ' do not sum to 1.'])
    end

    num_prod_sec = numel(sec_codes);
    M_sec_conc = sparse(1:num_prod_sec,sec_codes,sec_factors,num_prod_sec,num_sec); % #producing sectors x #sectors concordance matrix for given commodity
    
end