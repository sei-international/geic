function T_prod = extract_FAO_production(years,save_outputs)

% Function to extract and simplify FAO production data for given
% years. Data relating to both non-coniferous and coniferous timber is
% converted from m3 to tonnes and is aggregated over non-coniferous and
% coniferous timber commodities, respectively.
% Date: 28-Jul-2023

% Inputs
%{
years - double; row vector of years;
save_outputs - logical; choose whether or not to save outputs with true or false
%}

% Outputs
%{
T_prod - table; table of production data with
                columns AreaCode, ItemCode, ElementCode, Year, and Value
%}
    
    switch nargin
        case 1
            save_outputs = false;
    end

    %% Crop production data
    disp('Reading in crop production data')
    T_prod_cl = readtable('Production_Crops_Livestock_E_All_Data_(Normalized).csv');

    % Remove rows of production table that are not used
    i_delete = ~ismember(T_prod_cl.Year,years);
    T_prod_cl(i_delete,:)=[];

    % Remove columns of production table that are not used
    j_delete = ~ismember(T_prod_cl.Properties.VariableNames,{'ItemCode','AreaCode','ElementCode','Value','Year'});
    T_prod_cl(:,j_delete) = [];
    
    %% Timber production data
    disp('Reading in timber production data')
    T_prod_timber = readtable('Forestry_E_All_Data_(Normalized).csv');

    % Remove rows of production table that are not used
    i_delete = ~ismember(T_prod_timber.Year,years) | ~ismember(T_prod_timber.ElementCode,5516); % 5516 is Production
    T_prod_timber(i_delete,:)=[];
    
    % Remove columns of production table that are not used
    j_delete = ~ismember(T_prod_timber.Properties.VariableNames,{'ItemCode','AreaCode','ElementCode','Value','Year'});
    T_prod_timber(:,j_delete) = [];
    
    %% Convert timber data from m3 to tonnes and aggregate over coniferous and non-coniferous commodities
    T_prod_timber = aggregate_FAO_timber_production_data(T_prod_timber);

    %% Connectenate and save data
    T_prod = [T_prod_cl;T_prod_timber];

    if save_outputs

        % Get path for folder in which to save data
        if ~exist('IOTA_extracted_data','dir')
            p = strsplit(path,';');
            main_folder = p{1};
            cd(main_folder)
    
            mkdir('IOTA_extracted_data')
        end

        % Set the current directory to the relevant folder
        p = strsplit(path,';');
        idx = cell2mat(cellfun(@(x)contains(x,'IOTA_extracted_data'),p,'UniformOutput',false));
        f = p(idx);
        save_folder = f{1};
        cd(save_folder);

        if numel(years)==1
            filename = ['T_FAO_prod_' num2str(years) '.mat'];
        else
            filename = ['T_FAO_prod_' num2str(years(1)) '_' num2str(years(end)) '.mat'];
        end
        save(filename,'T_prod')
    
    end

end
