function T_prod_timber_aggregate = aggregate_FAO_timber_production_data(T_prod_timber)
% This function:
% (a) converts timber production data from m3 to tonnes, using 
% different conversion factors for coniferous and non-coniferous timber in
% tropical, non-tropical, and partially tropical countries
% (b) aggregates timber production data to coniferous and non-coniferous 
% timber
% Date: 28-Jul-2023

% Inputs
%{
T_prod_timber - table; table of un-agreggated timber production data with
                columns AreaCode, ItemCode, ElementCode, Year, and Value
%}

% Outputs
%{
T_prod_timber_aggregate - table; table of agreggated timber production data with
                          columns AreaCode, ItemCode, ElementCode, Year, and Value
%}
    disp('Aggregating FAO timber production data')
    
    %% Convert production data from m3 to tonnes
    % Conversion factors from m3 to tonnes
    tonnes_per_m3_c = 0.7;    % coniferous timber
    tonnes_per_m3_n_t = 0.73; % non-coniferous timber in tropical countries
    tonnes_per_m3_n_n = 0.8;  % non-coniferous timber in non-tropical countries
    tonnes_per_m3_n_p = (tonnes_per_m3_n_t + tonnes_per_m3_n_n)/2; % non-coniferous timber in partially tropical countries
    
    % Get lists of timber commodity codes
    [~,~,~,physical_ctimber_commodity_list_prod,...  - double; produced coniferous timber commmodity codes
            ~,...
            physical_ntimber_commodity_list_prod,...  - double; produced non-coniferous timber commmodity codes
            ~]...
                = get_physical_commodity_list();
    
    % Get table of tropical countries: these are either fully tropical 
    % ('TRUE') or partially tropical ('FALSE')
    T_trop = readtable('tropical-countries-2023_SAC.csv');
    is_fully_tropical = ismember(T_trop.fullyTropical,{'TRUE'}); % convert from cell to logical
    
    ctries_trop = T_trop.FAO_AreaCode;
    ctries_full_trop = ctries_trop(is_fully_tropical);
    ctries_part_trop = ctries_trop(~is_fully_tropical);
    
    % Convert production values from m3 to tonnes for each combination of
    % type of wood and classification of country of production

    % coniferous, all countries
    T_prod_c = T_prod_timber(ismember(T_prod_timber.ItemCode,physical_ctimber_commodity_list_prod),:);
    T_prod_c.Value = tonnes_per_m3_c*T_prod_c.Value;

    % non-coniferous, fully tropical countries
    T_prod_n_t = T_prod_timber(ismember(T_prod_timber.ItemCode,physical_ntimber_commodity_list_prod) ...
                               & ismember(T_prod_timber.AreaCode,ctries_full_trop),:);
    T_prod_n_t.Value = tonnes_per_m3_n_t*T_prod_n_t.Value;

    % non-coniferous, non-tropical countries
    T_prod_n_n = T_prod_timber(ismember(T_prod_timber.ItemCode,physical_ntimber_commodity_list_prod) ...
                               & ~ismember(T_prod_timber.AreaCode,ctries_trop),:);
    T_prod_n_n.Value = tonnes_per_m3_n_n*T_prod_n_n.Value;

    % non-coniferous, partially tropical countries
    T_prod_n_p = T_prod_timber(ismember(T_prod_timber.ItemCode,physical_ntimber_commodity_list_prod) ...
                               & ismember(T_prod_timber.AreaCode,ctries_part_trop),:);
    T_prod_n_p.Value = tonnes_per_m3_n_p*T_prod_n_p.Value;

    % Concatenate converted tables
    T_prod_conv = [T_prod_c;T_prod_n_t;T_prod_n_n;T_prod_n_p];

        % Check that no data has been lost during value conversion
        T_prod_timber_reduced = T_prod_timber(ismember(T_prod_timber.ItemCode,[physical_ctimber_commodity_list_prod,physical_ntimber_commodity_list_prod]),:);
        if size(T_prod_timber_reduced,1) > size(T_prod_conv,1)
            error('Some timber production data has been lost during conversion from m3 to tonnes')
        end

    %% Aggregate timber data over coniferous and non-coniferous commodities
    % The code for 'Coniferous timber' is set to be -2
    % The code for 'Non-coniferous timber' is set to be -3
    
    % Create new columns of table containing aggregate commodity codes and
    % names
    IOTA_com_code = zeros(size(T_prod_conv,1),1);
    IOTA_com_name = cell(size(IOTA_com_code));
    
    idx_con = ismember(T_prod_conv.ItemCode,physical_ctimber_commodity_list_prod);
    IOTA_com_code(idx_con) = -2;
    
    idx_non_con = ismember(T_prod_conv.ItemCode,physical_ntimber_commodity_list_prod);
    IOTA_com_code(idx_non_con) = -3;
    IOTA_com_name(idx_non_con) = repmat({'Non-coniferous timber'},sum(idx_non_con),1);

    T_prod_conv.IOTA_com_code = IOTA_com_code;
    T_prod_conv.IOTA_com_name = IOTA_com_name;

    % Aggregate
    grp_vars = ismember(T_prod_conv.Properties.VariableNames,{'AreaCode','ElementCode','Year','IOTA_com_code'});
    T_prod_conv_agg = groupsummary(T_prod_conv,grp_vars,'sum','Value');
    T_prod_conv_agg.GroupCount = [];
    T_prod_timber_aggregate = renamevars(T_prod_conv_agg,{'sum_Value','IOTA_com_code'},{'Value','ItemCode'});

        
        % Check that no data has been lost during aggregation
        if abs(sum(T_prod_timber_aggregate.Value) - sum(T_prod_conv.Value))/sum(T_prod_conv.Value) > 1e-12
            error('Some timber production data has been lost during aggregatation')
        end

end