function [T_impacts_dense,T_flags] = run_IOTA(years,commodity_codes,MRIO_name,trade_data_name,save_folder_name)
    
    max_rel_diff_prod = 0;
    max_abs_diff_prod = 0;

% Inputs
%{
commodity_codes - double; vector of commodity codes
year            - double; vector of commodity codes
MRIO_name       - char; choice of MRIO ('EXIOBASE', 'GTAP_11', etc.)
save_folder_name - char; optional input: If not specified, results are 
                   not saved. If specified as 'automatic' then individual 
                   results tables for each year and a single concatenated 
                   results table are saved as csv files in a folder with 
                   the name ['IOTA_' MRIO_name '_' trade_data_name '_' time
                   '_' date]. Otherwise, these results are saved in a 
                   folder with the given name 'save_folder_name'.
%}

    %% Catch errors
    % Check that inputs are correctly defined
    if ~ismember(class(years),{'double'}) || ~ismember(class(commodity_codes),{'double'})
        error('Input incorrectly defined')
    end

    output_will_be_saved = false;

    switch nargin
        case 4
            if ~ismember(trade_data_name,{'imports','exports','reconciled'})
                error('Input incorrectly defined: the string "trade_data_name", if specified, must be either "imports","exports", or "reconciled".')
            end
        case 5
            if ~ismember(trade_data_name,{'imports','exports','reconciled'})
                error('Input incorrectly defined: the string "trade_data_name", if specified, must be either "imports","exports", or "reconciled".')
            end

            if ~ismember(class(save_folder_name),{'string','char'})
                error('Input incorrectly defined: "save_folder_name" must be a string or character array.')
            end
            output_will_be_saved = true;

    end

    if ismember(save_folder_name,{'automatic'})
        date_time_split = strsplit(datestr(datetime),' ');            % today's date and time
        date_str = strjoin(strsplit(date_time_split{1},'-'),'');
        time_str = strjoin(strsplit(date_time_split{2},':'),'');
        save_folder_name = ['IOTA_' MRIO_name '_' trade_data_name '_' time_str '_' date_str];
    end

    if ~output_will_be_saved
        warning('Output files will not be saved. To save output files, specify the string "save_filename" as an input.')
    end

    %% Set up
    % Ensure that the variables 'years' and 'commodity_codes' are row
    % vectors
    years = years(:)';
    commodity_codes = commodity_codes(:)';

    % Load regional and commodity concordance tables
    disp('Loading regional and commodity concordance tables')
    regional_concordance = readtable('regional_concordance.xlsx','Sheet','FAO_to_MRIO_conc');
    commodity_concordance = readtable('commodity_concordance.xlsx','Format','auto');

        % Check that all specified commodities are listed in the commodity
        % concordance table
        if any(~ismember(commodity_codes,commodity_concordance.FAO_ItemCode))
            error('One of the commdities listed in commodity_codes is not listed in the commodity concordance table.')
            %commodity_codes(~ismember(commodity_codes,commodity_concordance.FAO_ItemCode)) = [];
        end

    % Extract/Load FAO production and trade data. (If the data has already
    % been extracted and saved then load it. Otherwise extract it.)
    disp('Loading/extracting all production and trade data')

    date_split = strsplit(date,'-');            % today's date, split into day, month, and year
    current_year = str2double(date_split(end)); % current year
    years_prod = 1995:(current_year - 2);       % years for which to load production data
    years_trade = 2005:(current_year - 2);      % years for which to load trade data
    
    filename_prod = ['T_FAO_prod_' num2str(years_prod(1)) '_' num2str(years_prod(end)) '.mat'];
    filename_trade  = ['T_FAO_COMTRADE_trade_' num2str(years_trade(1)) '_' num2str(years_trade(end)) '.mat'];

    if exist(filename_prod,'file') && exist(filename_trade,'file')
        
        load(filename_prod,'T_prod')
        load(filename_trade,'T_trade')

        % check if data covers all the years specified for the IOTA results
        years_prod_data = unique(T_prod.Year);
        years_trade_data = unique(T_trade.Year);
    
        if min(years)<min([years_prod_data;years_trade_data]) || max(years)>max([years_prod_data;years_trade_data])
            need_to_extract_prod_trade_data = true;
        else
            need_to_extract_prod_trade_data = false;
        end
    else
        need_to_extract_prod_trade_data = true;
    end
    
    if need_to_extract_prod_trade_data
        disp('Extracting production and export data from raw FAO and COMTRADE data.')
            
        save_files = true;

        % For saving files, set the current directory to the relevant folder
        if ~exist('IOTA_extracted_data','dir')
                p = strsplit(path,';');
                idx = contains(p,'IOTA-main');
                p = p(idx);
                slen = cellfun(@(x)length(x),p);
                [~,i]=min(slen);
                main_folder = p{i};
                cd(main_folder)
        
                mkdir('IOTA_extracted_data')
                addpath([main_folder,'\IOTA_extracted_data']);
                cd([main_folder,'\IOTA_extracted_data']);
        else
            p = strsplit(path,';');
            idx = contains(p,'IOTA_extracted_data');
            f = p(idx);
            cd(f{1});
        end

        T_prod = extract_FAO_production(years_prod,save_files);
        T_trade = extract_FAO_COMTRADE_trade(years_trade,save_files);

    end
    
    % Load or obtain intesities tables and store in a cell array
    disp('Loading/creating intensities tables')
    
    [T_land_use_intensities,...
        T_deforestation_intensities,...
        T_water_intensities,...
        T_Chaudhary_intensities,...
        T_spa_intensities,...
        T_LIFE_intensities] = get_intensitites_all(T_prod);
    
    intensities_tables = {T_land_use_intensities, ...
                        T_deforestation_intensities, ...
                        T_water_intensities,...
                        T_Chaudhary_intensities,...
                        T_spa_intensities,...
                        T_LIFE_intensities};

    % Create empty table to store results
    T_impacts_dense = array2table(zeros(0)); % table without zero entries
    T_flags = array2table(zeros(0));

    %% Get results one year at a time
    for year = years

        max_rel_diff_prod_year = 0;
        max_abs_diff_prod_year = 0;

        % Create empty tables to store results for given year
        T_impacts_dense_year = array2table(zeros(0)); % table with all zero entries
        
        %% Load MRIO data
        year_str = num2str(year);
        disp(['Loading MRIO data for ' year_str])
    
        filename_L = [MRIO_name '_L_' year_str '.mat'];
        filename_x = [MRIO_name '_x_' year_str '.mat'];
        filename_Y = [MRIO_name '_Y_total_' year_str '.mat'];
        filename_Z = [MRIO_name '_Z_' year_str '.mat'];

        if exist(filename_L,'file') && exist(filename_x,'file') && exist(filename_Y,'file') && exist(filename_Z,'file')
            load(filename_L,'L');
            load(filename_x,'x');
            load(filename_Y,'Y_total');
            load(filename_Z,'Z');
        else
            error('Need to prepare MRIO data')
        end

        num_reg = size(Y_total,2);
        num_sec = size(Y_total,1)/num_reg;
    
        for FAO_commodity_code = commodity_codes
            
            %% Compute material footprints for commodity in given year and store in table
            FAO_commodity_code_str = num2str(FAO_commodity_code);
            FAO_commodity_name = commodity_concordance.FAO_Item(ismember(commodity_concordance.FAO_ItemCode,FAO_commodity_code));
            disp(['Computing material footprint for commodity ' FAO_commodity_code_str ' (' FAO_commodity_name{:} ') in ' year_str])
    
            % Extract relevant production and (unbalanced) trade data
            [T_un,P,country_codes] = get_trade_prod_cc(T_prod,T_trade,FAO_commodity_code,year);

            if ismember(trade_data_name,{'imports'})
                T_un = T_un{1};
                P = P{1};
                country_codes = country_codes{1};
            elseif ismember(trade_data_name,{'exports'})
                T_un = T_un{2};
                P = P{2};
                country_codes = country_codes{2};
            elseif ismember(trade_data_name,{'reconciled'})
                T_un = T_un{3};
                P = P{3};
                country_codes = country_codes{3};
            end

            % Compute the re-export matrix. This step balances the data if
            % necessary, and deletes any countries that have zero Domestic
            % Material Input (DMI)
            
            [R,country_idx,report] = get_re_export_matrix(T_un,P);
            
                % Check that total produced quantity is preserved
                P = P(country_idx); % rearrange production vector in order of matrix R (some countries may have been removed if they have zero Domestic Material Input after constraining trade by production)
                rel_diff_prod = abs(P - sum(R,2))./P;

                if max(rel_diff_prod) > 1e-12
                    error(['After re-export algorithm: total production is not conserved for commodity "' FAO_commodity_name{:} '" in year ' year_str])
                end
        
            if ~isempty(report)
                T_flag_item = table(year,FAO_commodity_code,FAO_commodity_name);
                T_flag_item = [T_flag_item,report];

                T_flags = [T_flags;T_flag_item];
            end

            country_codes = country_codes(country_idx);
            
            if ~isempty(country_codes)
            
                % Construct concordance matrices
                [M_reg_conc,M_sec_conc] = get_reg_sec_conc(MRIO_name,num_reg,num_sec,year,FAO_commodity_code,country_codes,regional_concordance,commodity_concordance);
        
                % Compute material footprint
                L_hybrid = get_hybrid_Leontief(R,L,x,Z,num_reg,num_sec,M_reg_conc,M_sec_conc); % Hybridised Leontief matrix
                M = L_hybrid*Y_total; % Matrix of material footprints
                
                % Catch errors
                if any(isnan(M))
                    error(['Material footprint has NaN entry for commodity ' FAO_commodity_code_str ' in ' year_str])
                end
        
                % Store material footprints in a table
                % For each non-zero entry in the material footprinys matrix, retrieve 
                % codes and names of consuming region and producing country
                idx_M = (1:numel(M))';
                num_ctries = size(M,1);
                
                cons_reg_code = ceil(idx_M./num_ctries); % consuming region codes
                
                if ismember(MRIO_name,{'EXIOBASE'})
                    [bin_name,idx_name] = ismember(cons_reg_code,regional_concordance.DESIRE_code);
                    cons_reg_name = regional_concordance.DESIRE_name(idx_name(bin_name)); % consuming region names
                else
                    col = ismember(regional_concordance.Properties.VariableNames,[MRIO_name '_code']);
                    [bin_name,idx_name] = ismember(cons_reg_code,regional_concordance{:,col});
                    reg_names = regional_concordance{:,{[MRIO_name '_name']}}; % list of all consuming region names
                    cons_reg_name = reg_names(idx_name(bin_name)); % consuming region names
                end
            
                prod_ctry_idx = idx_M - (cons_reg_code-1)*num_ctries;
                prod_ctry_code = country_codes(prod_ctry_idx); % producing country codes
        
                [bin_name,idx_name] = ismember(prod_ctry_code,regional_concordance.FAO_code);
                prod_ctry_name = regional_concordance.FAO_name(idx_name(bin_name)); % producing country names
        
                % number of country-region pairs that have non-zero associated material
                % footprint
                num_pairs = numel(M);
                
                year_rep = repmat(year,num_pairs,1);
                com_code_rep = repmat(FAO_commodity_code,num_pairs,1);
                com_name_rep = repmat(FAO_commodity_name,num_pairs,1);
                
                % Create table of results for the given commodity, year and
                % impact type
                vals = M(:);
                T_com_year = table(year_rep,com_code_rep,com_name_rep,...
                                       prod_ctry_code,prod_ctry_name,...
                                       cons_reg_code,cons_reg_name,vals);
        
                T_com_year.Properties.VariableNames{end} = 'production_embedded_in_consumption__tonnes';

                    % Check that total produced quantity is preserved
                    rel_diff_prod = abs(P-sum(M,2))./P;
    
                    if max(rel_diff_prod) > 1e-10
                        idx = rel_diff_prod > 1e-10;
                        ctry_cds = country_codes(idx);

                        if any(abs(P(idx) - sum(M(idx,:),2)) > 1)
                            error(['After hybridisation: total production is not conserved for commodity "' FAO_commodity_name{:} '" in countries ' num2str(ctry_cds') ' in year ' year_str])
                        end

                        max_rel_diff_prod_year = max(max_rel_diff_prod_year,max(rel_diff_prod));
                        max_abs_diff_prod_year = max(max_abs_diff_prod_year,max(abs(P(idx) - sum(M(idx,:),2))));

                        max_rel_diff_prod = max(max_rel_diff_prod,max(rel_diff_prod));
                        max_abs_diff_prod = max(max_abs_diff_prod,max(abs(P(idx) - sum(M(idx,:),2))));
                    end
        
                %% Apply impact intensities to get impacts due to material footprint and store in table
                % Create an empty table to store results for the given commodity in
                % the given year
        
                for T_cell = intensities_tables
                    T = T_cell{:};
                    idx = ismember(T.Properties.VariableNames,{'Year','FAO_ItemCode','FAO_producing_country_code'});
                    impact_types = T.Properties.VariableNames(~idx);
                    for impact_type_cell = impact_types
                        
                        impact_type = impact_type_cell{:};
                        impacts = get_impacts(M,T,year,FAO_commodity_code,country_codes,impact_type); % num_prod_countries x (num_sec*num_reg) double; matrix of impacts
        
                        impacts(isnan(impacts)) = 0;
                        
                        % Create table of results for the given commodity, year and
                        % impact type
                        vals = impacts(:);
                        T_com_year_imp = table(year_rep,com_code_rep,com_name_rep,...
                                               prod_ctry_code,prod_ctry_name,...
                                               cons_reg_code,cons_reg_name,vals);
                        
                        % Name the impact variable (remove suffix '_per_tonne' from variable name)
                        if contains(impact_type,'_per_tonne')
                            name_split = strsplit(impact_type,'_');
                            T_com_year_imp.Properties.VariableNames{end} = strjoin(name_split(1:(end-2)),'_');
                        else
                            T_com_year_imp.Properties.VariableNames{end} = impact_type;
                        end
        
                        T_com_year = join(T_com_year,T_com_year_imp);
        
        
                    end % loop over impact types

                end % loop over intensities tables
                
                %% Append results for the given commodity to results tables for the given year
                idx = T_com_year.production_embedded_in_consumption__tonnes == 0;
                T_com_year(idx,:) = [];
                T_impacts_dense_year = [T_impacts_dense_year;T_com_year];

            else
                % Flag that no results is given
                flag = T_flags.flag;
                flag{end} = ['NO RESULT. ' flag{end}];
                T_flags.flag = flag;

            end
    
        end % loop over commodities

        %% Aggregate cattle commodities in the given year
        % Get physical cattle commodity codes
        [~,~,physical_cattle_commodity_list] = get_physical_commodity_list();

        % Extract subtable of cattle commodities and aggregate values
        idx_ctl = ismember(T_impacts_dense_year.com_code_rep,physical_cattle_commodity_list);
        T_iyc = T_impacts_dense_year(idx_ctl,:); % subtable of cattle commodities

        impact_types_all = T_iyc.Properties.VariableNames(8:end); % impact variables
        grp_vars = ~ismember(T_iyc.Properties.VariableNames,[{'com_code_rep','com_name_rep'},impact_types_all]);
        sum_vars = ismember(T_iyc.Properties.VariableNames,impact_types_all);
        sum_var_names = T_iyc.Properties.VariableNames(sum_vars); % names of impact types

        T_iyc = groupsummary(T_iyc,grp_vars,'sum',sum_vars); % aggregation
        T_iyc.com_code_rep = repmat(-1,size(T_iyc,1),1); % add column of commodity codes
        T_iyc.com_name_rep = repmat({'Cattle and buffalo meat, plus associated co-products'},size(T_iyc,1),1); % add column of commodity names
        T_iyc.GroupCount = []; % delete group count column

        sum_var_names_new = cellfun(@(x)['sum_' x],sum_var_names,'UniformOutput',false);
        T_iyc = renamevars(T_iyc,sum_var_names_new,sum_var_names); % rename variables

        % Delete rows of table concerning disaggregated cattle commodities
        % and append aggregated table
        T_impacts_dense_year(idx_ctl,:) = [];
        T_impacts_dense_year = [T_impacts_dense_year;T_iyc];

        %% Aggregate timber commodities in the given year
        % Extract subtable of timber commodities and aggregate values
        idx_timb = ismember(T_impacts_dense_year.com_code_rep,[-2,-3]);
        T_iyt = T_impacts_dense_year(idx_timb,:); % subtable of timber commodities

        impact_types_all = T_iyt.Properties.VariableNames(8:end); % impact variables
        grp_vars = ~ismember(T_iyt.Properties.VariableNames,[{'com_code_rep','com_name_rep'},impact_types_all]);
        sum_vars = ismember(T_iyt.Properties.VariableNames,impact_types_all);
        sum_var_names = T_iyt.Properties.VariableNames(sum_vars); % names of impact types

        T_iyt = groupsummary(T_iyt,grp_vars,'sum',sum_vars); % aggregation
        T_iyt.com_code_rep = repmat(-4,size(T_iyt,1),1); % add column of commodity codes
        T_iyt.com_name_rep = repmat({'Industrial roundwood'},size(T_iyt,1),1); % add column of commodity names
        T_iyt.GroupCount = []; % delete group count column

        sum_var_names_new = cellfun(@(x)['sum_' x],sum_var_names,'UniformOutput',false);
        T_iyt = renamevars(T_iyt,sum_var_names_new,sum_var_names); % rename variables

        % Delete rows of table concerning disaggregated timber commodities
        % and append aggregated table
        T_impacts_dense_year(idx_timb,:) = [];
        T_impacts_dense_year = [T_impacts_dense_year;T_iyt];

        %% Rename variables
        T_impacts_dense_year.Properties.VariableNames(1:7) = {'year','FAO_commodity_code','FAO_commodity_name','FAO_producing_country_code','FAO_producing_country_name',[MRIO_name '_region_code'],[MRIO_name '_region_name']};


        %% Save results for the given year
        switch nargin
            case 5

                % Set folder in which to save results
                if ~exist('IOTA_results','dir')
                    p = strsplit(path,';');
                    idx = contains(p,'IOTA-main');
                    p = p(idx);
                    slen = cellfun(@(x)length(x),p);
                    [~,i]=min(slen);
                    main_folder = p{i};
                    cd(main_folder)
            
                    mkdir('IOTA_results')
                    results_folder = [main_folder,'\IOTA_results'];
                    addpath(results_folder);
                    
                else
                    p = strsplit(path,';');
                    idx = contains(p,'IOTA_results');
                    f = p(idx);
                    results_folder = f{1};
                end
        
                cd(results_folder);
                
                if ~exist(save_folder_name)
                    mkdir(save_folder_name)
                end
    
                cd(save_folder_name)
                
                % Save results table
                writetable(T_impacts_dense_year,[save_folder_name '_' year_str '.csv'])

        end

        %% If results are not to be saved, concatenate tables iteratively
        switch nargin
            case 4
                if ~exist('T_impacts_dense','var')
                    T_impacts_dense = T_impacts_dense_year;
                else
                    T_impacts_dense = [T_impacts_dense;T_impacts_dense_year];
                end
        end
    
        disp(['max rel diff prod year = ' num2str(max_rel_diff_prod_year)])
        disp(['max abs diff prod year = ' num2str(max_abs_diff_prod_year)])

    end % loop over years

    disp(['max rel diff prod overall = ' num2str(max_rel_diff_prod)])
    disp(['max abs diff prod overall = ' num2str(max_abs_diff_prod)])

    %% Concatenate tables and save full table
    switch nargin
        case 5
    
        T_impacts_dense = array2table(zeros(0));
    
        for year = years
            year_str = num2str(year);
            filename = [save_folder_name '_' year_str '.csv'];
            T_impacts_dense_year = readtable(filename);
            T_impacts_dense = [T_impacts_dense;T_impacts_dense_year];
        end

        % Save table
        writetable(T_impacts_dense,[save_folder_name '.csv'])

    end

    %}

end