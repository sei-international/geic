function impacts = get_impacts(M,T,year,FAO_ItemCode,country_codes,impact_type)
% 25/04/23
% Inputs
%{
T             - table; table of intensities
year          - 1x1 double; chosen year
FAO_ItemCode  - 1x1 double; FAO item code for given commodity
country_codes - num_countries x 1 double; codes of countries involved in
                production and trade of the given commodity
                (output of extract_prod_exp.m)
impact_type   - string; name of impact type as listed in the headers of the
                table T
%}
% Output
%{
impacts - num_prod_countries x size(M,2) double; matrix of impacts
%}    
    
    %disp(['Computing ' impact_type ' for commodity ' num2str(FAO_ItemCode) ' in ' num2str(year)])

    %% Extract the relevant intensities
    % Extract intensities for given year and commodity
    [~,~,physical_cattle_commodity_list] = get_physical_commodity_list();
    
    if any(FAO_ItemCode == physical_cattle_commodity_list)
        FAO_ItemCode = -1;
    end

    
    % This loop deals with time-averaged intenisites
    if any(ismember(T.Properties.VariableNames,{'Year'}))
        
        % If intensities are per year
        idx =  T.Year == year  & T.FAO_ItemCode == FAO_ItemCode;    
        T = T(idx,:);

    else
        % If intensities are time-averaged (only true for Chaudhary)
        idx = T.FAO_ItemCode == FAO_ItemCode;
        
        T = T(idx,:);
    end
    
    % Extract intensities as a double
    T_var_names = T.Properties.VariableNames;
    idx = ismember(T_var_names,impact_type);
    intensities_all = table2array(T(:,idx));

    % Create a vector of intensities
    [in_T,idx] =  ismember(country_codes,T.FAO_producing_country_code);
    intensities = zeros(size(M,1),1);
    intensities(in_T)=intensities_all(idx(in_T));
    
    %% Multiply rows of material footprint matrix by corresponding impact intensities
    impacts = intensities.*M;


end