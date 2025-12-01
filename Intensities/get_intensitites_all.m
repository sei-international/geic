function [T_land_use_intensities,...
    T_deforestation_intensities,...
    T_water_intensities,...
    T_Chaudhary_intensities,...
    T_spa_intensities,...
    T_LIFE_intensities] = get_intensitites_all(T_prod)

% Function to get all intensities tables. If an intensities table has 
% already been computed then it is loaded, otherwise subfunctions, located
% at the bottom of this script, are called to generate it.
% Date: 18-Oct-2023

    % For saving files: set the current directory to the relevant folder
    if ~exist('intensities_tables','dir')
            p = strsplit(path,';');
            idx = contains(p,'IOTA-main\Intensities');
            p = p(idx);
            slen = cellfun(@(x)length(x),p);
            [~,i]=min(slen);
            main_folder = p{i};
            cd(main_folder)
    
            mkdir('intensities_tables')
            addpath([main_folder,'\intensities_tables']);
            cd([main_folder,'\intensities_tables']);
    else
        p = strsplit(path,';');
        idx = contains(p,'intensities_tables');
        f = p(idx);
        cd(f{1});
    end
    
    p = strsplit(path,';');
    idx = contains(p,'intensities_tables');
    p = p(idx);
    slen = cellfun(@(x)length(x),p);
    [~,i]=min(slen);
    save_folder = p{i};
    cd(save_folder);
    
    %% Land use intensities
    % If the intensities table has already been computed, load it. 
    % Otherwise, calculate intensities and save the table.
    filename = 'land_use_intensities.csv';

    if exist(filename,'file')
        T_land_use_intensities = readtable('land_use_intensities.csv');
    else
        disp('Computing land use intensities')
        T_land_use_intensities = get_land_use_intensities(T_prod);
        cd(save_folder); % reset the current directory to the relevant folder before saving
        writetable(T_land_use_intensities,'land_use_intensities.csv','Delimiter',';','Encoding','UTF-8') 
    end
    
    %% Deforestation intensities
    % If the intensities table has already been computed, load it. 
    % Otherwise, calculate intensities and save the table.
    filename = 'deforestation_intensities.csv';

    if exist(filename,'file')
        T_deforestation_intensities = readtable('deforestation_intensities.csv');
    else
        disp('Computing deforestation intensities')
        regional_concordance = readtable('regional_concordance.xlsx','Sheet','FAO_to_MRIO_conc');
        T_deforestation_intensities = get_deforestation_intensities(T_prod,regional_concordance);
        cd(save_folder); % reset the current directory to the relevant folder before saving
        writetable(T_deforestation_intensities,'deforestation_intensities.csv','Delimiter',';','Encoding','UTF-8') 
    end
    
    %% Water intensities
    % If the intensities table has already been computed, load it. 
    % Otherwise, calculate intensities and save the table.
    filename = 'water_intensities.csv';

    if exist(filename,'file')
        T_water_intensities = readtable('water_intensities.csv');
    else
        disp('Computing water intensities')
        T_water_intensities = get_water_intensities(T_prod);
        cd(save_folder); % reset the current directory to the relevant folder before saving
        writetable(T_water_intensities,'water_intensities.csv','Delimiter',';','Encoding','UTF-8') 
    end
    
    %% Chaudhary intensities
    % If the intensities table has already been computed, load it. 
    % Otherwise, calculate intensities and save the table.
    filename = 'Chaudhary_intensities.csv';

    if exist(filename,'file')
        T_Chaudhary_intensities = readtable('Chaudhary_intensities.csv');
    else
        disp('Loading species loss intensities')
        T_Chaudhary_intensities = get_Chaudhary_intensities();
        cd(save_folder); % reset the current directory to the relevant folder before saving
        writetable(T_Chaudhary_intensities,'Chaudhary_intensities.csv','Delimiter',';','Encoding','UTF-8')         
    end
    
    %% Species hectare intensities
    % If the intensities table has already been computed, load it. 
    % Otherwise, calculate intensities and save the table.
    filename = 'species_hectare_intensities.csv';

    if exist(filename,'file')
        T_spa_intensities = readtable('species_hectare_intensities.csv');
    % else
    %     disp('Computing species hectare intensities')
    %     T_spa_intensities = get_spa_intensities(T_prod);
    %     cd(save_folder); % reset the current directory to the relevant folder before saving
    %     writetable(T_spa_intensities,'species_hectare_intensities.csv','Delimiter',';','Encoding','UTF-8')                 
    % end
    else
        disp('Need to compute species hectares intensities')
        % code not in this script currently... see "mapspam_area_comparison"
    end

    %% LIFE intensities
    % If the intensities table has already been computed, load it. 
    % Otherwise, calculate intensities and save the table.
    filename = 'LIFE_intensities.csv';

    if exist(filename,'file')
        T_LIFE_intensities = readtable('LIFE_intensities.csv');
    else
        disp('Need to compute LIFE intensities')
        % code not in this script currently... see "mapspam_area_comparison"
    end

end

%%%% Function to calculate land use intensities
function T_land_use_intensities = get_land_use_intensities(T_prod_all)
% This function computes land use intensities
% Date: 28-Jul-2023
   
    % Extract and join tables of areas and production values
    T_area = T_prod_all(T_prod_all.ElementCode == 5312,:);
    T_area = renamevars(T_area,'Value','ValueArea');
    T_area.ElementCode = [];

    T_prod = T_prod_all(T_prod_all.ElementCode == 5510,:);
    T_prod = renamevars(T_prod,'Value','ValueProd');
    T_prod.ElementCode = [];

    T_prod_area = innerjoin(T_area,T_prod);

    % Calculate land use intensities
    T_prod_area.land_use_int = T_prod_area.ValueArea./T_prod_area.ValueProd;
    
    % Set the output
    T_land_use_intensities = renamevars(T_prod_area,{'AreaCode','ItemCode','land_use_int'}, ...
        {'FAO_producing_country_code','FAO_ItemCode','cropland_area_harvested_embedded_in_consumption__ha_per_tonne'});
    T_land_use_intensities.ValueArea = [];
    T_land_use_intensities.ValueProd = [];

    % Check to see if computation was necessary or if yields could have
    % been used directly
    T_yield = T_prod_all(T_prod_all.ElementCode == 5419,:);
    T = join(T_yield,T_prod_area);
    if size(T,1) == size(T_prod_area,1) && size(T,1) < size(T_yield,1)
        disp(['Some yield data is given in FAO data directly but cannot be recovered using area and production data.' ...
            'Use FAO yield data to calculate land use intensities.'])
        hectograms_per_tonne = 1e+4;
        T_yield.land_use_int = hectograms_per_tonne./T_yield.Value;
        T_land_use_intensities = renamevars(T_yield,'land_use_int','cropland_area_harvested_embedded_in_consumption__ha_per_tonne');
        T_land_use_intensities.Value = [];
    elseif size(T,1) == size(T_yield,1) && size(T,1) < size(T_prod_area,1)
        disp('Calculating yield values using area and production data gives extra yield values from those given directly in the FAO data.')
    elseif size(T_yield,1) == size(T_prod_area,1)
        disp('All possible yield values are already given in the FAO data.')
    else
        error('Need to use a mixture of raw FAO yield data and computed yields from area and production data to obtain all possible land use intensities.')
    end

end

%%%% Function to calculate deforestation intensities
function T_deforestation_intensities = get_deforestation_intensities(T_prod_all,regional_concordance)
    
    % Load deforestation data and concordances
    % T_deforestation_data = readtable('Singh_et_al_Deforestation_embodiment_v11.13-final.xlsx','Sheet','Deforestation attribution');
    % T_deforestation_data = readtable('DeDuCE_Deforestation_embodiment_v1.0.0 (2001-2022).xlsx','Sheet','Deforestation attribution');
    % T_deforestation_data = readtable('DeDuCE_Deforestation_attribution_v1.0.1 (2001-2022).xlsx','Sheet','Deforestation attribution');
    T_deforestation_data = readtable('DeDuCE_Deforestation_attribution_v1.1.0 (2001-2023).xlsx','Sheet','Deforestation attribution');
    extra_vars = {'Continent_CountryGroup','ISO','CommodityGroup'};
    T_deforestation_data(:,extra_vars) = [];

    T_def_area_conc = readtable('deforestation_area_concordance.csv');
    
    T_def_com_conc = readtable('deforestation_commodity_concordance.csv');
    
    % Add a column to the deforestation data table specifying FAO country code
    % using FAO country concordance
    T_deforestation_data = renamevars(T_deforestation_data,'ProducerCountry','Producer_country');
    T_def = innerjoin(T_deforestation_data,T_def_area_conc);
    
    % Add a column to the deforestation data table specifying FAO commodity code using FAO commodity concordance
    T_def_com_conc.Notes = [];
    T_def_com_conc = renamevars(T_def_com_conc,'Deforestation_commodity_name','Commodity');
    T_def = innerjoin(T_def,T_def_com_conc);

    % Delete any unnecessary variables and rename variables
    T_def.Commodity = [];
    T_def.Producer_country = [];
    T_def.FAO_name = [];
%     T_def.EmissionsFromPeatDrainage_MtCO2_ = [];
    T_def.PeatlandDrainageEmissions_MtCO2_ = [];
    T_def.IntegratedQualityIndex = [];
    T_def(:,contains(T_def.Properties.VariableNames,'Unamortized')) = [];
    
    T_def = renamevars(T_def,{'FAO_code','FAO_Commodity_Code'},{'AreaCode','ItemCode'});

    years = unique(T_def.Year);
    T_prod_all = T_prod_all(ismember(T_prod_all.Year,years) & ismember(T_prod_all.ElementCode,[5510,5516]),:); % 5510 is crop production, 5516 is timber production
    T_prod_all.ElementCode = [];
    
    % Get cattle commodity list
    [~,~,physical_cattle_commodity_list] = get_physical_commodity_list();

    % Aggregate production data over cattle commodities
    T_prod_agg = T_prod_all;
    idx = ismember(T_prod_agg.ItemCode,physical_cattle_commodity_list);
    T_prod_agg.ItemCode(idx) = -ones(sum(idx),1); % set combined cattle commoodities code to -1
    T_prod_agg = groupsummary(T_prod_agg,{'AreaCode','ItemCode','Year'},"sum","Value");
    T_prod_agg = renamevars(T_prod_agg,'sum_Value','Value');
    T_prod_agg.GroupCount = [];

    % Aggregate production data over timber commodities
    con_and_non_con_timber_codes = [-2,-3];
    idx = ismember(T_prod_agg.ItemCode,con_and_non_con_timber_codes);
    T_prod_agg.ItemCode(idx) = -4*ones(sum(idx),1); % set combined timber commodities code to -4
    T_prod_agg = groupsummary(T_prod_agg,{'AreaCode','ItemCode','Year'},"sum","Value");
    T_prod_agg = renamevars(T_prod_agg,'sum_Value','Value');
    T_prod_agg.GroupCount = [];

    % Aggregate deforestation data over cattle and timber commodities
    grp_vars = {'AreaCode','ItemCode','Year'};
    ind_vars = T_def.Properties.VariableNames(~ismember(T_def.Properties.VariableNames,grp_vars)); % names of indicator variables
    T_def_agg = groupsummary(T_def,grp_vars,"sum",ind_vars);
    T_def_agg.GroupCount = [];
    
    sum_vars = cellfun(@(x)['sum_' x], ind_vars,'UniformOutput',false);
    T_def_agg = renamevars(T_def_agg,sum_vars,ind_vars);

    % For years upto and including 2005, map 'Serbia' (272) onto
    % 'Serbia and Montenegro' (186), and for years upto and including 2010,
    % map 'Sudan' (276) onto 'Sudan (former)' (206). In transition years, 
    % there may be production data for both former and current countries.
    % Hence, we duplicate deforestation here. For 2006, duplicate
    % rows for 'Serbia' (272) and label as 'Serbia and Montenegro' (186), 
    % and for 2011 duplicate rows for 'Sudan' (276) and label as 'Sudan 
    % (former)' (206). Note that this may result in double counting of the
    % deforestation data if there are genuine overlaps in the production
    % data (e.g., both Sudan and Sudan (former) produce timber that is 
    % linked to deforestation in 2011), so we have an error check later in
    % the code to make sure that this doesn't happen. Note also that 
    % 'Montenegro' and 'South Sudan' are not listed in the deforestation 
    % data set. If they were, the deforestation data pre-2006/2011 for 
    % Serbia and Montenegro/Sudan and South Sudan would instead need to be 
    % aggregated before joining with production data and computing 
    % intensities.
    former_country_codes = [186;  % Serbia and Montenegro
                            206]; % Sudan (former)
    current_country_codes = [272,273;  % Serbia, Montenegro
                             276,277]; % South Sudan, Sudan

    for i=1:numel(former_country_codes)
        f_i = former_country_codes(i);
        c_i = current_country_codes(i,:);
        
        ey_i = regional_concordance.End_year(regional_concordance.FAO_code == f_i);

        idx = T_def_agg.Year < ey_i & ismember(T_def_agg.AreaCode,c_i);
        T_def_agg.AreaCode(idx) = repmat(f_i,sum(idx),1);

        idx = T_def_agg.Year == ey_i & ismember(T_def_agg.AreaCode,c_i);
        T_f = T_def_agg(idx,:);
        T_f.AreaCode = repmat(f_i,sum(idx),1);
        T_def_agg = [T_def_agg;T_f];

    end

    % Join deforestation and production data
    % NB: this joined table will be shorter than the aggregated
    % deforestation table because there are country/com/year combinations
    % for which there is deforestation data but no production data
    T_def_prod = innerjoin(T_def_agg,T_prod_agg);

    % Calculate intensities for each indicator variable
    prod_val = T_def_prod.Value; % production values

    for ind_var = ind_vars
        
        % Extract indicator values from table
        ind_val = T_def_prod{:,ind_var}; % vector of indicator values
        
        % Calculate intensities
        if contains(ind_var,'MtCO2')
            % If the indicator is given in MtCO2 then apply conversion
            % factor from MtCO2 to tCO2
            tonnes_per_megatonnes = 1e+6;
            T_def_prod.def_int = tonnes_per_megatonnes*ind_val./prod_val; % intensities

%             ind_var_conv = replace(ind_var{:},'MtCO2','tCO2');
            ind_var_conv = replace(ind_var{:},["MtCO2","Deforestation"],["tCO2","Def"]);
            T_def_prod = renamevars(T_def_prod,'def_int',[ind_var_conv 'per_tonne']); % rename intensities variable

        else
            T_def_prod.def_int = ind_val./prod_val; % intensities
            T_def_prod = renamevars(T_def_prod,'def_int',[ind_var{:} 'per_tonne']); % rename intensities variable
        end

        %sum(T_def_prod.Value.*T_def_prod{:,end});
        %sum(T_def_prod{:,ind_var{:}});

    end

    % Duplicate rows for timber commodities using item codes -2 
    % (coniferous timber) and -3 (non-coniferous timber)
    idx = T_def_prod.ItemCode == -4;
    T_def_prod_timb = T_def_prod(idx,:);
    
    T_def_prod_c = T_def_prod_timb;
    T_def_prod_c.ItemCode = -2*ones(size(T_def_prod_c,1),1); % subtable for coniferous timber commodities

    T_def_prod_n = T_def_prod_timb;
    T_def_prod_n.ItemCode = -3*ones(size(T_def_prod_n,1),1); % subtable for non-coniferous timber commodities

    T_def_prod(idx,:) = []; % delete rows for general timber commodities

    T_def_prod = [T_def_prod;T_def_prod_c;T_def_prod_n]; % append rows for coniferous and non-coniferous timber commodities

        % Check that data for 'Sudan (former)' does not overlap with data
        % for 'Sudan' and 'South Sudan'. Similarly for 'Serbia and 
        % Montenegro' and 'Serbia' and 'Montenegro'.
        former_country_codes = [186;  % Serbia and Montenegro
                            206]; % Sudan (former)
        current_country_codes = [272,273;  % Serbia, Montenegro
                             276,277]; % South Sudan, Sudan

        for i=1:numel(former_country_codes)
            
            f_i = former_country_codes(i);
            c_i = current_country_codes(i,:);

            for year = 2005:max(T_def_prod.Year)
                
                cds = T_def_prod.AreaCode(T_def_prod.Year==year & ismember(T_def_prod.AreaCode,[f_i,c_i]),:);

                % If both former and current countries appear in a single
                % year, return an error
                if any(any(cds==f_i)) && any(ismember(cds,c_i))
                    if i==1
                        error(['Sudan needs to be treated differently when constructing species ...' ...
                            'hectare intensities table: both "Sudan (former)" and at least ' ...
                            'one of "Sudan" and "South Sudan" have intensities for the year ' num2str(year)])
                    elseif i==2
                        error(['Serbia and Montenegro need to be treated differently when constructing species ...' ...
                            'hectare intensities table: both "Serbia and Montenegro" and at least ' ...
                            'one of "Serbia" and "Montenegro" have intensities for the year ' num2str(year)])
                    end
                end
            end
        end

    % Set the output
    T_deforestation_intensities = T_def_prod;

%     vars_old = {'Year','AreaCode','ItemCode',...
%         'DeforestationRisk_Amortized_ha_per_tonne',...
%         'DeforestationEmissionsExcl_PeatDrainage_tCO2_per_tonne',...
%         'DeforestationEmissionsIncl_PeatDrainage_tCO2_per_tonne'};

    vars_old = {'Year','AreaCode','ItemCode',...
        'DeforestationRisk_Amortized_ha_per_tonne',...
        'DefEmissionsExcl_PeatDrainage_Amortized_tCO2_per_tonne',...
        'DefEmissionsIncl_PeatDrainage_Amortized_tCO2_per_tonne'};

    vars_new = {'Year','FAO_producing_country_code','FAO_ItemCode',...
        'def_risk_embedded_in_consumption_amoritized__ha_per_tonne',...
        'def_emis_excl_peat_drainage_embedded_in_cons__tCO2_per_tonne',...
        'def_emis_incl_peat_drainage_embedded_in_cons__tCO2_per_tonne'};

    T_deforestation_intensities = renamevars(T_deforestation_intensities,vars_old,vars_new);
    T_deforestation_intensities = T_deforestation_intensities(:,vars_new);

end

%%%% Function to calculate water intensities
function T_water_intensities = get_water_intensities(T_prod_all)
% Function to get table of water intensities for crop commodities only
% Date: 26-Jul-2023

    %% Get relevant crop list (double)
    [~,physical_crop_commodity_list] = get_physical_commodity_list();
    
    %% Read in and reshape blue/green water intensities data
    % Read table of global average blue and green water use
    T_WFN_global_averages = readtable("WFN global averages.xlsx",'sheet','GLOBAL AVERAGES','Range','A2:J292');
    
    % Extract global average green water intensities (odd indices)
    GlobalAverageGreen = T_WFN_global_averages.GlobalAverage(1:2:end);
    GlobalAverageGreen(isnan(GlobalAverageGreen)) = 0;
    
    % Extract global average green water intensities (even indices)
    GlobalAverageBlue = T_WFN_global_averages.GlobalAverage(2:2:end);
    GlobalAverageBlue(isnan(GlobalAverageBlue)) = 0;
    
    % Rearrange table: Each commodity has two rows - one for green and one for
    % blue water. Change this so that data for each commodity is contained in a
    % single row.
    T_WFN_global_averages(2:2:end,:) = [];    % delete every other row of global averages table
    T_WFN_global_averages.GlobalAverage = []; % delete values column
    T_WFN_global_averages.GlobalAverageBlue = GlobalAverageBlue;   % create column of global average blue water intensities
    T_WFN_global_averages.GlobalAverageGreen = GlobalAverageGreen; % create column of global average blue water intensities
    
    % Create reduced table of global average intensities
    T_WFN_global_average_intensities = T_WFN_global_averages(:,{'ProductCode_FAOSTAT_','ProductDescription_FAOSTAT_','GlobalAverageBlue','GlobalAverageGreen'});
    
    % Get raw data for blue/green water intensities
    T_blue_green_WFN = readtable("blue green WFN.csv");        % full table
    T_blue_WFN = T_blue_green_WFN(ismember(T_blue_green_WFN.Var3,'Blue'),:);   % blue water intensities only
    T_green_WFN = T_blue_green_WFN(ismember(T_blue_green_WFN.Var3,'Green'),:); % green water intensities only
    if any(size(T_blue_WFN) ~= size(T_green_WFN))
        error('Sizes of blue and green water intensities data sets do not match')
    end
    
    % Reshape data from wide to long form
    reg_no = size(T_blue_WFN,2) - 3; % number of regions
    com_no = size(T_blue_WFN,1);     % number of commodities
    
    T_blue_green_WFN_long = array2table(zeros(reg_no * com_no,6),'VariableNames',{'AreaCode','Area','ItemCode','Item','Ref_blue','Ref_green'});
    T_blue_green_WFN_long.ItemCode = reshape(repmat(T_blue_WFN{:,1}',[reg_no,1]),[reg_no * com_no,1]);
    T_blue_green_WFN_long.Item = reshape(repmat(T_blue_WFN{:,2}',[reg_no,1]),[reg_no * com_no,1]);
    T_blue_green_WFN_long.AreaCode = repmat(T_blue_green_WFN{1,4:end}',[com_no,1]);
    T_blue_green_WFN_long.Area = repmat(T_blue_green_WFN{2,4:end}',[com_no,1]);
    T_blue_green_WFN_long.Ref_blue = reshape(T_blue_WFN{:,4:end}',[reg_no * com_no,1]);
    T_blue_green_WFN_long.Ref_green = reshape(T_green_WFN{:,4:end}',[reg_no * com_no,1]);

    % Reference data is given for 'Serbia and Montenegro' (186) but not for
    % 'Serbia' (272) or 'Montenegro' (273). Similarly for 'Sudan (former)'
    % (206), but not for 'Sudan' (276) or 'South Sudan' (277).
    % Add in reference data for country codes (272, 273, 276, 277) by
    % copying data from former countries
    former_country_codes = [186;  % Serbia and Montenegro
                            206]; % Sudan (former)
    current_country_codes = [272,273;  % Serbia, Montenegro
                         276,277]; % South Sudan, Sudan

    for i=1:numel(former_country_codes)
        f_i = former_country_codes(i);
        c_i = current_country_codes(i,:);

        idx_i = T_blue_green_WFN_long.AreaCode == f_i;

        T_i = T_blue_green_WFN_long(idx_i,:);
        T_i = repmat(T_i,numel(c_i),1);

        s = sum(idx_i);

        for j = 1:numel(c_i)
            T_i.AreaCode(((j-1)*s+1):j*s) = repmat(c_i(j),s,1);
        end

        T_blue_green_WFN_long = [T_blue_green_WFN_long;T_i];

    end
    
    % Any commodity/country pair for which there is no green water data should not have blue
    % water data
    nan_check = (~isnan(T_blue_green_WFN_long.Ref_blue) & isnan(T_blue_green_WFN_long.Ref_green));
    if any(nan_check)
        error('There is a commodity/country pair for which there is no green water data but there is blue water data')
    end
    
    % If a country/commodity pair has green water data but no blue water data,
    % set the blue water value to zero
    nan_check = (isnan(T_blue_green_WFN_long.Ref_blue) & ~isnan(T_blue_green_WFN_long.Ref_green));
    if any(nan_check)
        T_blue_green_WFN_long.Ref_blue(nan_check) = 0;
    end
    
    %% Get AWARE scarcity factors
    T_AWARE = readtable("AWARE_2023_SAC.csv");
    
    %% Get country coordinates
    T_country_coordinates = readtable("country_coordinates_SAC.xlsx"); % read in country coordinates table
    T_country_coordinates(ismember(T_country_coordinates.FAO_name,'N/A'),:) = []; % delete any irrelevant data
    FAO_countries = T_country_coordinates.FAO_code; % list of FAO country codes
    FAO_countries_str = compose('%d',FAO_countries);
    
    % Calculate Euclidean distance between each pair of countries using
    % coordinates and store in wide format
    T_country_distances_weighted = array2table(zeros(numel(FAO_countries)),'VariableNames', FAO_countries_str, 'RowNames', FAO_countries_str);
    
    lat = repmat(T_country_coordinates.latitude,1,numel(FAO_countries));
    long = repmat(T_country_coordinates.longitude,1,numel(FAO_countries));
    
    ctry_dist = sqrt((lat - lat').^2 + (long - long').^2);
    
    % Convert distances into weightings
    max_dist = 10; % set maximum distance above which countries are not considered neighbours
    B = 0.25;
    A = 1./(1-exp(-max_dist.*B));
    C = 1 - A;
    
    T_country_distances_weighting = A * exp(-B * ctry_dist) + C;
    T_country_distances_weighting(eye(size(T_country_distances_weighting)) == 1) = 0;
    T_country_distances_weighting(T_country_distances_weighting < 0) = 0;
    T_country_distances_weighting(isnan(T_country_distances_weighting)) = 0;
    
    T_country_distances_weighted(:,:) = num2cell(T_country_distances_weighting);
    
    %% Get relevant production data
    switch nargin
        case 0
            date_split = strsplit(date,'-');            % today's date, split into day, month, and year
            current_year = str2double(date_split(end)); % current year
            prod_years = 1995:(current_year - 2);       % years for which to load production data
        
            % Check if file with production data has already been created and if so
            % load it
            filename_prod = ['T_FAO_prod_' num2str(prod_years(1)) '_' num2str(prod_years(end)) '.mat'];
        
            if exist(filename_prod,'file')
                
                load(filename_prod,'T_prod')
                T_prod_all = T_prod;
        
                clear T_prod
        
            % otherwise, extract the data and save a file
            else

                save_outputs = true;
                T_prod_all = extract_FAO_production(prod_years,save_outputs);

            end
    end
    T_prod_all(~ismember(T_prod_all.ItemCode, physical_crop_commodity_list),:) = []; % filter out irrelevant commodities
    T_prod_all(T_prod_all.AreaCode >= 351,:) = []; % filter out irrelevant regions/countries
    
    %% Calculate yield for aggregated baseline period
    % Production for baseline years 1995-2005
    baseline_years = 1995:2005;
    T_prod_baseline = T_prod_all(ismember(T_prod_all.Year,baseline_years),:);
    T_prod_baseline_agg = groupsummary(T_prod_baseline,["AreaCode","ItemCode","ElementCode"],"sum","Value");
    T_prod_baseline_agg(T_prod_baseline_agg.sum_Value == 0,:) = [];
    
    T_prod_baseline = T_prod_baseline_agg(ismember(T_prod_baseline_agg.ElementCode,5510),:);
    T_prod_baseline = renamevars(T_prod_baseline,"sum_Value","Value_prod");
    T_area_baseline = T_prod_baseline_agg(ismember(T_prod_baseline_agg.ElementCode,5312),:);
    T_area_baseline = renamevars(T_area_baseline,"sum_Value","Value_area");
    
    % Join prod and area data
    T_prod_area_baseline = outerjoin(T_prod_baseline, T_area_baseline, 'Keys', {'AreaCode', 'ItemCode'}, 'MergeKeys', true, 'Type', 'left');
   
    % Replace NaNs with 0s
    T_prod_area_baseline.Value_prod(isnan(T_prod_area_baseline.Value_prod)) = 0;
    T_prod_area_baseline.Value_area(isnan(T_prod_area_baseline.Value_area)) = 0;
    
    T_prod_area_baseline = T_prod_area_baseline(:, {'AreaCode', 'ItemCode', 'Value_prod', 'Value_area'});
    T_prod_area_baseline.Yield_baseline = T_prod_area_baseline.Value_prod ./ T_prod_area_baseline.Value_area;
    
    %% Get yields in years after and including 2005
    min_year = min(T_prod_all.Year);
    max_year = max(T_prod_all.Year);
    T_prod_years = T_prod_all(ismember(T_prod_all.Year, min_year:max_year),:);
    T_prod = T_prod_years(ismember(T_prod_years.ElementCode,5510),:);
    T_prod = renamevars(T_prod,"Value","Value_prod");
    T_prod(T_prod.Value_prod == 0,:) = [];
    T_area = T_prod_years(ismember(T_prod_years.ElementCode,5312),:);
    T_area = renamevars(T_area,"Value","Value_area");
    
    % join full prod and area data
    T_prod_area = outerjoin(T_prod, T_area, 'Keys', {'AreaCode', 'ItemCode', 'Year'}, 'MergeKeys', true, 'Type', 'left');
    
    % Replace NaNs with 0s
    T_prod_area.Value_prod(isnan(T_prod_area.Value_prod)) = 0;
    T_prod_area.Value_area(isnan(T_prod_area.Value_area)) = 0;
    
    T_prod_area = T_prod_area(:, {'Year','AreaCode', 'ItemCode', 'Value_prod', 'Value_area'});
    T_prod_area.Yield_year = T_prod_area.Value_prod ./ T_prod_area.Value_area;
    
    %% Calculate yield factors (ratio of yield in given year to baseline yield)
    T_prod_area = outerjoin(T_prod_area, T_prod_area_baseline(:, ["AreaCode", "ItemCode", "Yield_baseline"]), 'Keys', {'AreaCode', 'ItemCode'}, 'MergeKeys', true, 'Type', 'left');
    T_prod_area.Yield_factor = T_prod_area.Yield_year ./ T_prod_area.Yield_baseline;
    
    % If precisely one of area or baseline yield is zero, the yield factor
    % is Inf. In this case, set the yield factor to 1. If both are and
    % baseline yield are zero, the yield factor is NaN, in which case
    % intensities will be estimated using nearest neighbour or global
    % average
    T_prod_area.Yield_factor(isinf(T_prod_area.Yield_factor)) = 1;
    
    % join prod/area data with blue/green water baselines
    T_prod_area = outerjoin(T_prod_area, T_blue_green_WFN_long(:, ["AreaCode", "ItemCode", "Ref_blue", "Ref_green"]), 'Keys', {'AreaCode', 'ItemCode'}, 'MergeKeys', true, 'Type', 'left');
    
    % sort based on area codes and items codes
    [~, sortIndex] = sortrows([T_prod_area.AreaCode, T_prod_area.ItemCode]);
    T_prod_area = T_prod_area(sortIndex, :);
    
    % calculate annual blue/green intensities
    T_prod_area.Value_blue = T_prod_area.Ref_blue .* T_prod_area.Yield_factor;
    T_prod_area.Value_green = T_prod_area.Ref_green .* T_prod_area.Yield_factor;
    
    % set to zero for items not in water files
    WFN_ItemCodes = T_blue_WFN{:,1};
    T_prod_area.Value_blue(~ismember(T_prod_area.ItemCode,WFN_ItemCodes)) = 0;
    T_prod_area.Value_green(~ismember(T_prod_area.ItemCode,WFN_ItemCodes)) = 0;
    
    %% Fill in any gaps
    % Initialise table for estimated data to fill gaps
    idx_gaps = isnan(T_prod_area.Value_blue) | isnan(T_prod_area.Value_green);
    T_prod_area_gaps = T_prod_area(idx_gaps,:);
    
    % sort based on area codes and items codes
    [~,sortIndex] = unique([T_prod_area_gaps.AreaCode,T_prod_area_gaps.ItemCode],'rows');
    AreaItem_unique = T_prod_area_gaps(sortIndex,{'AreaCode','ItemCode'});
    
    % estimate intensities for each area/item combination in the list
    for i = 1:size(AreaItem_unique,1)
    
        area_i = AreaItem_unique.AreaCode(i);
        item_i = AreaItem_unique.ItemCode(i);
    
        % extract rows of table relevant to given area/item combination
        idx = ismember(T_prod_area_gaps.AreaCode,area_i) & ismember(T_prod_area_gaps.ItemCode,item_i);
        T_prod_area_gaps(idx,:);
        
        % find neighbours within distance and obtain weightings
        neighbour_weighting = T_country_distances_weighted{:,ismember(FAO_countries,area_i)};
        neighbours = FAO_countries(neighbour_weighting > 0);
        neighbour_weighting(neighbour_weighting <= 0) = [];
        
        % Get list of years for which data is needed
        years_i = T_prod_area_gaps.Year(idx);
    
        % initialise estimated lbue/green intensities
        Value_blue_est_i = zeros(numel(years_i,1));
        Value_green_est_i = zeros(numel(years_i,1));
    
        % initialise year count
        year_count = 0;
    
        for year_temp = years_i'
    
            year_count = year_count + 1;
    
            % Extract neighbour data
            T_prod_area_nbs = T_prod_area(ismember(T_prod_area.Year,year_temp) & ismember(T_prod_area.AreaCode,neighbours) & ismember(T_prod_area.ItemCode,item_i) & ~isnan(T_prod_area.Value_blue) & ~isnan(T_prod_area.Value_green),:);
            
            if ~isempty(T_prod_area_nbs)
                % if neighbour data available, use weightings to calculate
                % estimate
                [log,loc] = ismember(neighbours,T_prod_area_nbs.AreaCode);
                
                Value_blue = sum(T_prod_area_nbs.Value_blue(loc(log)) .* neighbour_weighting(log)) / sum(neighbour_weighting(log));
                Value_green = sum(T_prod_area_nbs.Value_green(loc(log)) .* neighbour_weighting(log)) / sum(neighbour_weighting(log));
                
                Value_blue_est_i(year_count) = Value_blue;
                Value_green_est_i(year_count) = Value_green;
            else
                % if no neighbour data available, use global average
                Value_blue = T_WFN_global_average_intensities.GlobalAverageBlue(ismember(T_WFN_global_average_intensities.ProductCode_FAOSTAT_,item_i));
                Value_green = T_WFN_global_average_intensities.GlobalAverageGreen(ismember(T_WFN_global_average_intensities.ProductCode_FAOSTAT_,item_i));
                
                Value_blue_est_i(year_count) = Value_blue;
                Value_green_est_i(year_count) = Value_green;
            end     
    
        end
        
        if any(isnan(Value_blue_est_i)) || any(isnan(Value_green_est_i))
            % check if any NaNs still exist
            error(['Item ' num2str(item_i) ' in country ' num2str(area_i) ' has been assigned a NaN value'])
        end
        
        T_prod_area_gaps.Value_blue(idx) = Value_blue_est_i;
        T_prod_area_gaps.Value_green(idx) = Value_green_est_i;
    end
    
    % Delete nan values from table and append neighbour/global average
    % estimates
    T_prod_area(idx_gaps,:) = [];
    T_prod_area = [T_prod_area;T_prod_area_gaps];

    % add AWARE scarcity values and calculate intensities
    T_prod_area = outerjoin(T_prod_area, T_AWARE(:, ["AreaCode", "Agg_CF_irri"]), 'Keys', {'AreaCode'}, 'MergeKeys', true, 'Type', 'left');
    T_prod_area.Scarcity_weighted_blue_water = T_prod_area.Value_blue .* T_prod_area.Agg_CF_irri;
    T_prod_area.Scarcity_weighted_blue_water(isnan(T_prod_area.Scarcity_weighted_blue_water)) = 0;

    % Check that data for 'Sudan (former)' does not overlap with data
    % for 'Sudan' and 'South Sudan'. Similarly for 'Serbia and 
    % Montenegro' and 'Serbia' and 'Montenegro'.
    former_country_codes = [186;  % Serbia and Montenegro
                        206]; % Sudan (former)
    current_country_codes = [272,273;  % Serbia, Montenegro
                         276,277]; % South Sudan, Sudan

    for i=1:numel(former_country_codes)
        f_i = former_country_codes(i);
        c_i = current_country_codes(i,:);

        for year = 2005:max(T_prod_area.Year)
            
            cds = T_prod_area.AreaCode(T_prod_area.Year==year & ismember(T_prod_area.AreaCode,[f_i,c_i]),:);

            % If both former and current countries appear in a single
            % year, return an error
            if any(any(cds==f_i)) && any(ismember(cds,c_i))
                if i==1
                    error(['Sudan needs to be treated differently when constructing species ...' ...
                        'hectare intensities table: both "Sudan (former)" and at least ' ...
                        'one of "Sudan" and "South Sudan" have intensities for the year ' num2str(year)])
                elseif i==2
                    error(['Serbia and Montenegro need to be treated differently when constructing species ...' ...
                        'hectare intensities table: both "Serbia and Montenegro" and at least ' ...
                        'one of "Serbia" and "Montenegro" have intensities for the year ' num2str(year)])
                end
            end
        end
    end
    
    % create and write out intensities table
    T_water_intensities = T_prod_area(:, ["Year","AreaCode","ItemCode","Value_blue","Value_green","Scarcity_weighted_blue_water"]);
    vars_old = {'AreaCode','ItemCode','Value_blue','Value_green','Scarcity_weighted_blue_water'};
    vars_new = {'FAO_producing_country_code','FAO_ItemCode',...
                'blue_water_use_embedded_in_consumption__m3_per_tonne',...
                'green_water_use_embedded_in_consumption__m3_per_tonne',...
                'scarcity_weighted_blue_water_use_embedded_in_cons__m3_per_tonne'};

    T_water_intensities = renamevars(T_water_intensities,vars_old,vars_new);
    
end

function T_Chaudhary_intensities = get_Chaudhary_intensities()

    %%%% Load and format Chaudhary intensities 
    % NB: the unit used in Chaudhary, Kastner (2016) is 'metric tons', 
    % i.e., metric tonnes
    disp('Formatting Chaudhary intensities')
    T_Chaudhary_intensities = readtable('chaudhary_outfile_v2.csv');
    [bin,idx] = ismember({'FAO_cropcode','FAO_countrycode','TotalRegionalSpeciesLostPerTon'},T_Chaudhary_intensities.Properties.VariableNames);
    T_Chaudhary_intensities = T_Chaudhary_intensities(:,idx(bin));
    T_Chaudhary_intensities.Properties.VariableNames = {'FAO_ItemCode','FAO_producing_country_code','predicted_species_loss_embedded_in_cons__species_lost_per_tonne'};
    
    % Duplicate 'Sudan (former)' (206) rows and allocate to both 'Sudan'
    % (276) and 'South Sudan' (277)
    sudan_former_code = 206;
    sudan_new_codes = [276,277];

    idx = T_Chaudhary_intensities.FAO_producing_country_code == sudan_former_code;
    s = sum(idx);

    T_sudan = T_Chaudhary_intensities(idx,:);
    T_sudan = [T_sudan;T_sudan];

    for i = 0:1
        T_sudan.FAO_producing_country_code((i*s+1):(i+1)*s) = repmat(sudan_new_codes(i+1),s,1);
    end

    T_Chaudhary_intensities = [T_Chaudhary_intensities;T_sudan];

end

function T = get_spa_intensities(T_prod)
% This function calculates species hectare per tonne intensities
% Date: 26-Jul-2023

    % If production data is not specified as an input, get it
    switch nargin
        case 0
                years = [2005,2010];
                save_outputs = false;
                T_prod = extract_FAO_production(years,save_outputs);
    end

    disp('Computing species per hectare intensities')

    % Get spieces hectare data and add rows to table for years other than
    % 2005 and 2010
    T_spa = get_species_ha_table(T_prod,true);

    for year = 2005:max(T_prod.Year)
        if ~any(T_spa.Year==year)
            years_spa = [2005,2010];
            [~,i] = min(abs(year - [2005,2010]));
            closest_year = years_spa(i);
            T_spa_year = T_spa(T_spa.Year==closest_year,:);
            T_spa_year.Year = year*ones(size(T_spa_year,1),1);
            T_spa = [T_spa;T_spa_year];
        end
    end
    
    % Trim production data to retain only non-zero production
    T_prod(T_prod.Value == 0 | T_prod.ElementCode ~= 5510,:) = [];

    % Join species hectare data with production data
    T = innerjoin(T_spa,T_prod);

        % Check that data for 'Sudan (former)' does not overlap with data
        % for 'Sudan' and 'South Sudan'. Similarly for 'Serbia and 
        % Montenegro' and 'Serbia' and 'Montenegro'.
        former_country_codes = [186;  % Serbia and Montenegro
                            206]; % Sudan (former)
        current_country_codes = [272,273;  % Serbia, Montenegro
                             276,277]; % South Sudan, Sudan

        for i=1:numel(former_country_codes)
            f_i = former_country_codes(i);
            c_i = current_country_codes(i,:);

            for year = 2005:max(T.Year)
                
                cds = T.AreaCode(T.Year==year & ismember(T.AreaCode,[f_i,c_i]),:);

                % If both former and current countries appear in a single
                % year, return an error
                if any(any(cds==f_i)) && any(ismember(cds,c_i))
                    if i==1
                        error(['Sudan needs to be treated differently when constructing species ...' ...
                            'hectare intensities table: both "Sudan (former)" and at least ' ...
                            'one of "Sudan" and "South Sudan" have intensities for the year ' num2str(year)])
                    elseif i==2
                        error(['Serbia and Montenegro need to be treated differently when constructing species ...' ...
                            'hectare intensities table: both "Serbia and Montenegro" and at least ' ...
                            'one of "Serbia" and "Montenegro" have intensities for the year ' num2str(year)])
                    end
                end
            end
        end

    % Delete any rows where the production value is zero
    T(T.Value == 0,:) = [];

    % Calculate species hectare per tonne intensities
    T.species_ha_int = T.species_ha./T.Value;

    % Format table
    T = T(:,{'Year','AreaCode','ItemCode','species_ha_int'});

    T = renamevars(T,{'AreaCode','ItemCode','species_ha_int'},{'FAO_producing_country_code','FAO_ItemCode','species_richness_area_embedded_in_cons__species_ha_per_tonne'});
    
end

%%%% Species hecatre values table
function T_spa = get_species_ha_table(T_prod,write_csv)
% This function loads species-hectare data and concords, which is given for
% mapspam commodities and LSIB countries, and concords it to FAO countries
% and commodities
% Date: 26-Jul-2023

    switch nargin
        case 1
            write_csv = false;
    end

    if exist('species_hectare_table.csv','file')
            T_spa = readtable("species_hectare_table.csv");
        return
    end

    regional_concordance = readtable('regional_concordance.xlsx','Sheet','FAO_to_MRIO_conc');
    LSIB_conc = readtable('regional_concordance.xlsx','Sheet','LSIB_to_FAO_conc');
    [~,i] = unique(LSIB_conc.LSIB_name);
    LSIB_conc = LSIB_conc(i,:);
    
    [idx,bin] = ismember(LSIB_conc.FAO_name,regional_concordance.FAO_name);
    
    FAO_code = zeros(size(LSIB_conc,1),1);
    FAO_code(idx) = regional_concordance.FAO_code(bin(idx));
    LSIB_conc.FAO_code = FAO_code;
    
    % Find the folder containing species hectare files and set this to be the
    % current directory
    p = strsplit(path,';');
    idx = cell2mat(cellfun(@(x)contains(x,'species_hectare_per_crop'),p,'UniformOutput',false));
    f = p(idx);
    data_folder = f{1};
    cd(data_folder);
    
    files = dir;
    
    for k = 1:size(dir,1)
        filename = files(k).name;
        if exist(filename,'file')==2
            T_k = readtable(filename);
            mapspam_crop_name = filename(~ismember(filename,'specieshectares__2010.csv'));
            T_k.mapspam_crop_name = cellstr(repmat(mapspam_crop_name,size(T_k,1),1));
        end
    
        if exist('T_spa','var')==1
            T_spa = [T_spa;T_k];
        elseif exist('T_k','var')==1
            T_spa = T_k;
        else
        end
    end

    % Covert to long form
    num_entries = size(T_spa,1);
    species_ha = [T_spa.yr2005_allSpecies;T_spa.yr2010_allSpecies];
    LSIB_name = [T_spa.country_na;T_spa.country_na];
    Year = [repmat(2005,num_entries,1);repmat(2010,num_entries,1)];
    mapspam_crop_name = [T_spa.mapspam_crop_name;T_spa.mapspam_crop_name];
    
    T_spa = table(LSIB_name,Year,mapspam_crop_name,species_ha);
    
    % Join to the country concordance and delete any countries that are not
    % concorded
    T_spa = join(T_spa,LSIB_conc);
    T_spa(T_spa.FAO_code==0,:)=[];

    % Duplicate rows for 'South Sudan' and 'Sudan' and assign to 'Sudan
    % (former)'. Similarly, duplicate rows for 'Serbia' and 'Montenegro' 
    % and assign to 'Serbia and Montenegro'. Intensities will then be
    % created automatically for the relevant countries in the relevant
    % years.
    former_country_codes = [186;  % Serbia and Montenegro
                            206]; % Sudan (former)
    current_country_codes = [272,273;  % Serbia, Montenegro
                             276,277]; % South Sudan, Sudan

    for i = 1:numel(former_country_codes)

        f_i = former_country_codes(i);
        c_i = current_country_codes(i,:);

        T_f = T_spa(ismember(T_spa.FAO_code,c_i),:); % generate a new table for the former country
        T_f.FAO_code = repmat(f_i,size(T_f,1),1);
        name_f = regional_concordance.FAO_name(regional_concordance.FAO_code == f_i);
        T_f.FAO_name = repmat(name_f,size(T_f,1),1);

        T_spa = [T_spa;T_f]; % append table for former country to the full table

    end
    
    % For each FAO country and given commodity, aggregate over LSIB countries
    % Note that this includes aggregation over the LSIB countries 'Sudan' 
    % and 'South Sudan' to give aggreate species hectare data for 'Sudan 
    % (former)'. Similarly for Serbia and Montenegro.
    T_spa = groupsummary(T_spa,[false true true false true true],'sum','species_ha');
    T_spa.GroupCount = [];
    
    % Join table to FAO commodity concordance
    mapspam_fao_com_conc = readtable('commodity_concordance.xlsx','Sheet','mapspam_to_FAO_2005_and_2010','Format','auto');
    j = ismember(mapspam_fao_com_conc.Properties.VariableNames,{'SPAM_SHORTNAME','FAOCODE_GROUPED_ProdCropsOnly'});
    mapspam_fao_com_conc = mapspam_fao_com_conc(:,j);
    mapspam_fao_com_conc.SPAM_SHORTNAME = cellfun(@(x)upper(x),mapspam_fao_com_conc.SPAM_SHORTNAME,'UniformOutput',false);
    mapspam_fao_com_conc.Properties.VariableNames = {'mapspam_crop_name','FAO_commodity_codes'};
    
    T_spa = innerjoin(T_spa,mapspam_fao_com_conc);
    
    % Aggregate over mapspam commodities
    T_spa = groupsummary(T_spa,[true false true true false true],'sum','sum_species_ha');
    
    % Rename variables and delete unnecessary variables
    T_spa.FAO_name = [];
    T_spa.GroupCount = [];
    T_spa = renamevars(T_spa,{'FAO_code','FAO_commodity_codes','sum_sum_species_ha'},{'AreaCode','ItemCode','species_ha'});

        % Check against old file
        %{
        spa_ha = readtable('species_ha_outfile_v5_2022-06-17_1202PM.csv','Format','auto');
        spa_ha.FAO_COUNTRYCODE = str2double(spa_ha.FAO_COUNTRYCODE);
        spa_ha = renamevars(spa_ha,{'FAO_COUNTRYCODE','FAO_CROPCODE_ALL','YEAR'},{'AreaCode','ItemCode','Year'});
        S = innerjoin(spa_ha,T_spa);
        max_diff = max(abs(S.SPECIES_HA - S.species_ha));
        %}

    % Convert into long form (for commodities)
    crop_classes = cellfun(@(x)strsplit(x,';'),T_spa.ItemCode,'UniformOutput',false); % cell array of crop classes
    idx = cellfun(@(x)numel(x),crop_classes)==1; % indices of table rows whose crop class contains a single commodity
        
    T_spa_1 = T_spa(idx,:); % subtable of crop classes containing a single commodity
    T_spa_1.ItemCode = str2double(T_spa_1.ItemCode);

    T_spa_mult = T_spa(~idx,:); % subtable of crop classes containing multiple commodities

    % For each class containing multiple commodities, replicate rows,
    % weighting impact by relative cropped area
    crops = cellfun(@(x)strsplit(x,';'),T_spa_mult.ItemCode,'UniformOutput',false); % crops in each class
    num_crops = cell2mat(cellfun(@(x)numel(x),crops,'UniformOutput',false));             % number of crops in each class
    num_crops_tot = sum(num_crops);
    country_code = T_spa_mult.AreaCode;
    impact = T_spa_mult.species_ha;
    year = T_spa_mult.Year;
        
    crops_split = zeros(num_crops_tot,1);
    country_code_split = zeros(num_crops_tot,1);
    impact_split = zeros(num_crops_tot,1);
    year_split = zeros(num_crops_tot,1);

    i1 = 0;

    w = waitbar(0,'get species ha table');

    for j = 1:size(num_crops,1)

        num_crops_j = num_crops(j);
        i0 = i1+1;
        i1 = i1+num_crops_j;
        
        crops_j = sort(str2double(cellfun(@(x)strtrim(x),crops{j},'UniformOutput',false)),"ascend");
        crops_split(i0:i1) = crops_j;
        
        if any(isnan(crops_split))
            error('There might be a crop list with a semi-colon at the end. Delete this in the excel file and try again.')
        end

        country_code_j = country_code(j);
        impact_j = impact(j);
        year_j = year(j);
        
        % Get realtive areas
        rel_areas = zeros(num_crops_j,1);
        T_area_j = T_prod(T_prod.Year == year_j & T_prod.ElementCode == 5312 & T_prod.AreaCode == country_code_j & ismember(T_prod.ItemCode,crops_j),:);
        T_prod_j = T_prod(T_prod.Year == year_j & T_prod.ElementCode == 5510 & T_prod.AreaCode == country_code_j & ismember(T_prod.ItemCode,crops_j),:);

        if sum(T_area_j.Value)>0 % there are area values for some commodities in the given country
            [idx,bin] = ismember(T_area_j.ItemCode,crops_j);
            rel_areas(bin(idx)) = T_area_j.Value./sum(T_area_j.Value);
        elseif sum(T_prod_j.Value)>0 % there are production values for some commodities in the given country
            [idx,bin] = ismember(T_prod_j.ItemCode,crops_j);
            rel_areas(bin(idx)) = T_prod_j.Value./sum(T_prod_j.Value);
        else
            rel_areas = (1/num_crops_j)*ones(num_crops_j,1);
        end

        country_code_split(i0:i1) = repmat(country_code_j,num_crops_j,1);
        impact_split(i0:i1) = impact_j*rel_areas;
        year_split(i0:i1) = repmat(year_j,num_crops_j,1);

        waitbar(j/size(num_crops,1),w,'get species ha table');

    end

    delete(w)

    % Create table
    T_spa_mult_reformatted = table(year_split,country_code_split,crops_split,impact_split);
    T_spa_mult_reformatted.Properties.VariableNames = {'Year','AreaCode','ItemCode','species_ha'};

    T_spa = [T_spa_1;T_spa_mult_reformatted];

    % Save file
    if write_csv
        filename = 'species_hectare_table.csv';
        
        % For saving files: set the current directory to the relevant folder
        p = strsplit(path,';');
        idx = contains(p,'intensities_tables');
        [~,i]=min(cellfun(@(x)length(x),p(idx)));
        save_folder = p{i};
        cd(save_folder);

        writetable(T_spa,filename);
    end

end
