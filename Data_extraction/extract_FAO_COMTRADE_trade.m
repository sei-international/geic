function T_trade = extract_FAO_COMTRADE_trade(years,save_outputs)

% Function to extract and simplify trade data for given years. FAO export 
% and/or import data is used for all commodities other than timber, for 
% which COMTRADE data is used. Coniferous timber is assigned the item code 
% -2, while non-coniferous timber is assigned the item code -3. All values 
% are in tonnes.

% Inputs
%{
years - double; row vector of years;
save_outputs - logical; choose whether or not to save outputs with true or false
%}

% Outputs
%{
T_trade  - table; table of export data with
                columns ReporterCountryCode, PartnerCountryCode, ItemCode,
                Year, and Value
%}

    switch nargin
        case 1
            save_outputs = false;
    end

    %% Crop and livestock trade data
    disp('Reading in crop trade data')
    T_trade_cl = readtable('Trade_DetailedTradeMatrix_E_All_Data_(Normalized).csv');

    % Remove columns of trade table that are not used
    j_delete = ~ismember(T_trade_cl.Properties.VariableNames,{'ItemCode','ReporterCountryCode','PartnerCountryCode','ElementCode','Year','Value'});
    T_trade_cl(:,j_delete) = [];

    % Remove rows of trade table that are not used
    element_codes = [5610,5910]; % 5610 is import quantity and 5910 is export quantity
    i_delete = ~ismember(T_trade_cl.Year,years) |  ~ismember(T_trade_cl.ElementCode,element_codes);
    T_trade_cl(i_delete,:)=[];
    clear i_delete


    %% Extract COMTRADE timber export data
    disp('Reading in timber export data')
    T_trade_timber = extract_COMTRADE_timber_trade(years);

    %% Connectenate and save data
    T_trade = [T_trade_cl;T_trade_timber];

    if save_outputs
    
        % Get path for folder in which to save data and set the current 
        % directory to the relevant folder
        if ~exist('IOTA_extracted_data','dir')
            p = strsplit(path,';');
            idx = contains(p,'IOTA-main');
            p = p(idx);
            slen = cellfun(@(x)length(x),p);
            [~,i]=min(slen);
            main_folder = p{i};
            cd(main_folder)
    
            mkdir('IOTA_extracted_data')
            save_folder = [main_folder,'\IOTA_extracted_data'];
            addpath(save_folder);
            
        else
            p = strsplit(path,';');
            idx = contains(p,'IOTA_extracted_data');
            f = p(idx);
            save_folder = f{1};
        end

        cd(save_folder);
        
        if numel(years)==1
            filename = ['T_FAO_COMTRADE_trade_' num2str(years) '.mat'];
        else
            filename = ['T_FAO_COMTRADE_trade_' num2str(years(1)) '_' num2str(years(end)) '.mat'];
        end
        save(filename,'T_trade')
    end

end

function T_trade_timber = extract_COMTRADE_timber_trade(years)

    % Set up table for timber exports and imports
    T_trade_timber = array2table(zeros(0,6),'VariableNames',{'ReporterCountryCode','PartnerCountryCode','ItemCode','Year','Value','ElementCode'});

    % Create concordance table for M49 codes and FAO codes
    regional_concordance = readtable('regional_concordance.xlsx');
    ctry_idx = ismember(regional_concordance.Classification,{'Country'});
    regional_concordance = regional_concordance(ctry_idx,:); % country concordance

    [idx,bin] = ismember({'M49_code','FAO_code'},regional_concordance.Properties.VariableNames);
    M49_FAO_conc = regional_concordance(:,bin(idx));
    M49_FAO_conc = unique(M49_FAO_conc,'rows'); % concordance of countries from M49 code to FAO code

    % Lists of HS commodity codes for coniferous and non-coniferous timber
    HS_con_non_con = {44032;...       % HS code for coniferous timber
                      [44034,44039]}; % HS codes for non-coniferous timber

    % Ensure 'years' is a row vector for use in 'for' loop
    years = years(:)';

    for year = years

        % Load tables of COMTRADE timber export and import data, add a
        % column to specify element (export quantity or import quantity),
        % and then concatenate tables
        year_str = num2str(year);

        % T_year_raw_exp = readtable(['COMTRADE_timber_exports_7_4_2023_' year_str '.csv']);
        % T_year_raw_exp = readtable(['COMTRADE_timber_exports_01_07_2024_' year_str '.csv']);
        opts = detectImportOptions(['COMTRADE_timber_exports_10_07_2025_' year_str '.csv']);
        opts.VariableNamesLine = 1;   % Force first row as header
        opts.DataLines = [2 Inf];     % Read data from row 2 onward
        T_year_raw_exp = readtable(['COMTRADE_timber_exports_10_07_2025_' year_str '.csv'], opts);
        T_year_raw_exp.ElementCode = repmat(5910,size(T_year_raw_exp,1),1);
        if isa(T_year_raw_exp.cifvalue,'cell')
            T_year_raw_exp.cifvalue = str2double(T_year_raw_exp.cifvalue); % if appears as cell in exp, need to convert to double to concatenate with imp
        end

        % T_year_raw_imp = readtable(['COMTRADE_timber_imports_10_9_2023_' year_str '.csv']);
        % T_year_raw_imp = readtable(['COMTRADE_timber_imports_01_07_2024_' year_str '.csv']);
        opts = detectImportOptions(['COMTRADE_timber_imports_10_07_2025_' year_str '.csv']);
        opts.VariableNamesLine = 1;   % Force first row as header
        opts.DataLines = [2 Inf];     % Read data from row 2 onward
        T_year_raw_imp = readtable(['COMTRADE_timber_imports_10_07_2025_' year_str '.csv'], opts);
        T_year_raw_imp.ElementCode = repmat(5610,size(T_year_raw_imp,1),1);
        
        T_year_raw = [T_year_raw_exp;T_year_raw_imp];

        % Delete any entries for which either reporter or partner
        % country is not listed in the country concordance (these are
        % regions)
        idx_0 = ~ismember(T_year_raw.reporterCode,regional_concordance.M49_code) | ~ismember(T_year_raw.partnerCode,regional_concordance.M49_code);
        T_year_raw(idx_0,:) = [];

        % Extract first five digits of HS commodity codes
        HS_code = floor(T_year_raw.cmdCode/10);

        for k=1:2

            % Specify item code: -2 for coniferous, -3 for non-coniferous
            item_code_k = -k-1;

            % Extract rows that correspond to coniferous and non-coniferous
            % timber, in turn
            idx = ismember(HS_code,HS_con_non_con{k});
            T_year_raw_k = T_year_raw(idx,:);

            % Extract M49 country codes for each entry and concord to FAO
            % country codes
            ReporterCountryCode_M49 = T_year_raw_k.reporterCode;
            T_ReporterCountryCode_M49 = table(ReporterCountryCode_M49,'VariableNames',{'M49_code'});
            [T_rep,idx_rep] = innerjoin(T_ReporterCountryCode_M49,M49_FAO_conc);
            T_rep(idx_rep,:) = T_rep;
            ReporterCountryCode = T_rep.FAO_code;

            PartnerCountryCode_M49 = T_year_raw_k.partnerCode;
            T_PartnerCountryCode_M49 = table(PartnerCountryCode_M49,'VariableNames',{'M49_code'});
            [T_par,idx_par] = innerjoin(T_PartnerCountryCode_M49,M49_FAO_conc);
            T_par(idx_par,:) = T_par;
            PartnerCountryCode = T_par.FAO_code;

            % Extract export masses and convert from kg to tonnes
            Value = (1/1000)*T_year_raw_k.netWgt;

            % Make a table for the given commodity in the given year
            num_rows = size(T_year_raw_k,1);
            ItemCode = repmat(item_code_k,num_rows,1);
            Year = repmat(year,num_rows,1);
            ElementCode = T_year_raw_k.ElementCode;
            T_year_k = table(ReporterCountryCode,PartnerCountryCode,ItemCode,Year,Value,ElementCode);

            % Delete any NaN values
            idx_nan = isnan(Value);
            T_year_k(idx_nan,:) = [];

            % Sum over commodities in the given class (coniferous or
            % non-coniferous)
            T_year_k = groupsummary(T_year_k,[true,true,true,true,false,true],'sum');
            T_year_k.GroupCount = [];
            T_year_k = renamevars(T_year_k,{'sum_Value'},{'Value'});

            % Store in the main table
            T_trade_timber = [T_trade_timber;T_year_k];

        end

    end

end