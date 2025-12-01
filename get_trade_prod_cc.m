function [T,P,country_codes,T_common,P_common,country_codes_common] = get_trade_prod_cc(T_prod,T_trade,FAO_ItemCode,year)
% 16/10/23
% Inputs
%{
T_prod - table; table of production in given year, extracted directly
               from FAOSTAT data file 'Trade_DetailedTradeMatrix_E_All_Data_(Normalized).csv'
T_exp   - table; table of trade in given year, extracted directly from
               FAOSTAT data file 'Production_Crops_Livestock_E_All_Data_(Normalized).csv'
FAO_ItemCode - 1x1 double; FAO item code for given commodity
year - 1x1 double; year
reporter_choice - string; string specifying choice of reporter: 'importer',
'exporter', or 'reconciled'
%}

% Outputs (outputs with subscript common are intended only for comparison 
% of import, export, and reconciled trade matrices)
%{
T             - 3 x 1 cell array, each cell containing a num_countries x
                num_countries double; raw trade matrices given by import
                data, export data, and reconciled trade data, in that
                order; exporters on the rows and importers on the columns. 
P             - 3 x 1 cell array, each cell containing a num_countries x 1 
                double; production values with indices corresponding to 
                import data, export data, and reconciled trade data, in 
                that order
country_codes - 3 x 1 cell array, each cell containing a num_countries x 1 
                double; codes of countries involved in production and trade
                of the given commodity with indices corresponding to 
                import data, export data, and reconciled trade data, in 
                that order
T_common - 3x1 cell array; cells contain imports, exports, and reconciled 
           trade matrices, respectively, with countries arranged according
           to a common list of country codes. Exporters on the rows and 
           importers on the columns.
P_common - 3x1 cell array; each cell contains the same production vector, 
           with countries arranged according to a common list of country 
           codes.
country_codes_common - 3x1 cell array; each cell contains the same vector
                       of country codes. Trade and production matrices in
                       the ..._common cell arrays are ordered according to
                       this list of country codes.
%}
% Example
%{
load('T_FAO_prod_1995_2021.mat','T_prod');
load('T_FAO_COMTRADE_trade_2005_2021.mat','T_trade');
FAO_ItemCode = 236;
year = 2017;

[T,P,country_codes,T_common,P_common,country_codes_common] = get_trade_prod_cc(T_prod,T_trade,FAO_ItemCode,year);
%}

    %% Delete irrelevant rows of production and trade tables
    % Delete rows that are irrelevant to commodity and year
    idx = ~(ismember(T_prod.ElementCode,[5510,5516]) & (T_prod.ItemCode == FAO_ItemCode) & (T_prod.Year == year)); % 5510 is production of crops and livestock, 5516 is production of timber
    T_prod(idx,:) = [];
    
    idx = ~((T_trade.ItemCode == FAO_ItemCode) & (T_trade.Year == year));
    T_trade(idx,:) = [];
    
    % Remove any rows with nan or zero values
    idx = isnan(T_prod.Value) | T_prod.Value==0;
    T_prod(idx,:) = [];
    
    idx = isnan(T_trade.Value) | T_trade.Value==0;
    T_trade(idx,:) = [];
    
    % Remove rows involving certain countries
    idx = (T_prod.AreaCode>=351 | T_prod.AreaCode==252 | T_prod.AreaCode == 254);
    T_prod(idx,:) = [];
    
    rep_country_codes  = T_trade.ReporterCountryCode;
    part_country_codes = T_trade.PartnerCountryCode;

    idx = (rep_country_codes>=351 | rep_country_codes==252 | rep_country_codes ==254 ...
                | part_country_codes>=351 | part_country_codes==252 | part_country_codes ==254);
    T_trade(idx,:)=[];

    %% Separate import and export tables
    T_imp = T_trade(ismember(T_trade.ElementCode,5610),:);
    T_imp.ElementCode = [];

    T_exp = T_trade(ismember(T_trade.ElementCode,5910),:);
    T_exp.ElementCode = [];

    C_imp_exp = {T_imp,T_exp};

    %% Create production vector, trade matrix, and country codes separately for imports and exports (countries may differ)
    T = cell(3,1);
    P = cell(3,1);
    country_codes = cell(3,1);

    for i = 1:2

        % Extract relevant trade data table
        T_trade_i = C_imp_exp{i};

        % Create country_codes cell containing the codes of all producing, reporting and partner countries
        rep_country_codes  = T_trade_i.ReporterCountryCode;
        part_country_codes = T_trade_i.PartnerCountryCode;
        prod_area_codes    = T_prod.AreaCode;
        
        country_codes_i = sort(unique([unique(prod_area_codes); unique(rep_country_codes); unique(part_country_codes)])); % codes of countries involved in production and trade of given commodity
        
        num_countries = numel(country_codes_i); % number of relevant countries
        
        % Find which entries of country_codes correspond to the producing, reporting and partner countries
        [~,idx] = ismember(prod_area_codes,country_codes_i);
        [~,rep_idx]  = ismember(rep_country_codes,country_codes_i);
        [~,part_idx] = ismember(part_country_codes,country_codes_i);
        
        % Production vector
        P_i = sparse(idx,ones(numel(idx),1),T_prod.Value,num_countries,1);
        
        % Trade matrix: reporters on rows and partners on columns
        T_i = sparse(rep_idx,part_idx,T_trade_i.Value,num_countries,num_countries);
    
            % Check that all data is used
            if abs(sum(T_prod.Value)-sum(P_i))/sum(T_prod.Value)>1e-12
                error(['Some production data is lost when creating trade matrix for commodity ' num2str(FAO_ItemCode) ' in the year ' num2str(year) '.'])
            elseif abs(sum(T_trade_i.Value)-sum(sum(T_i)))/sum(T_trade_i.Value)>1e-12
                error(['Some trade data is lost when creating trade matrix for commodity ' num2str(FAO_ItemCode) ' in the year ' num2str(year) '.'])
            end
        
        % Assign to cell arrays
        if i==1 % transpose imports matrix so that exporters are on the rows and importers are on the columns
            T_i = T_i';
        end
        T{i} = T_i;
        P{i} = P_i;
        country_codes{i} = country_codes_i;

    end

    % Get reconciled trade matrix
    i = 3;
    [T_i,P_i,country_codes_i,T_common,P_common,country_codes_common] = reconcile_trade_data(T,P,country_codes);
    T{i} = T_i;
    P{i} = P_i;
    country_codes{i} = country_codes_i;

end

function [T_rec,P_rec,cc_rec,T_common,P_common,cc_common] = reconcile_trade_data(T,P,country_codes)

% Function to costruct reconciled trade matrix given import and export data
% Inputs:
%{
T - 3x1 cell array; First two cells contain imports and exports matrices,
    respectively, with exporters on the rows and importers on the columns.
    Third cell is empty.
P - 3x1 cell array; First two cells contain production vectors ordered
    according to country codes of imports and exports respectively. Third 
    cell is empty.
country_codes - 3x1 cell array; First two cells contain country codes for 
                imports and exports respectively. Third cell is empty.
%}
% Outputs
%{
T_rec - num_countries x num_countries sparse double; reconciled trade
        matrix, with exporters on the rows and importers on the columns.
P_rec - num_countries x 1 sparse array; production vector ordered
        according to country codes of reconciled data
cc_rec - num_countries x 1 double; country codes of reconciled data
T_common - 3x1 cell array; cells contain imports, exports, and reconciled 
           trade matrices, respectively, with countries arranged according
           to a common list of country codes. Exporters on the rows and 
           importers on the columns.
P_common - 3x1 cell array; each cell contains the same production vector, 
           with countries arranged according to a common list of country 
           codes.
%}
    
    % Define import and export matrices with common country codes reference
    T_common = T;
    P_common = P;

    cc = sort(unique([country_codes{1};country_codes{2}])); % all country codes in ascending order
    n = numel(cc);

    for j=1:2
        
        T_j = T{j};
        P_j = P{j};

        cc_j = country_codes{j};
        
        [~,idx_in] = ismember(cc_j,cc);
        idx_out = setdiff(1:n,idx_in);
        
        % Insert zero entries into production vector
        P_j0 = zeros(n,1);
        P_j0(idx_in) = P_j;
        P_j = P_j0;

        % Insert zero rows and columns into trade matrices
        if ~isempty(idx_out)
            for i=idx_out(:)'
    
                if i==1
                    T_j = [zeros(size(T_j,1),1),T_j]; % insert column of zeros
                    T_j = [zeros(1,size(T_j,2));T_j]; % insert row of zeros
                elseif i<n
                    T_j = [T_j(:,1:(i-1)),zeros(size(T_j,1),1),T_j(:,i:end)]; % insert column of zeros
                    T_j = [T_j(1:(i-1),:);zeros(1,size(T_j,2));T_j(i:end,:)]; % insert row of zeros
                else
                    T_j = [T_j,zeros(size(T_j,1),1)]; % insert column of zeros
                    T_j = [T_j;zeros(1,size(T_j,2))]; % insert row of zeros
                end
            end
    
            T_common{j} = T_j;
            P_common{j} = P_j;

                % Check that only zero entries have been added in the given
                % rows and columns
                if sum(sum(T_j(:,idx_out)))~=0
                    error('Error when arranging trade data with respect to common country list')
                elseif sum(sum(T_j(idx_out,:)))~=0
                    error('Error when arranging trade data with respect to common country list')
                end
        end
    end

    P_common{3} = P_j;

    % Extract import and export matrices
    M = T_common{1}'; % import matrix (importers (reporters) on the rows and exporters (partners) on the columns)
    X = T_common{2};  % export matrix (transposed so that exporters (reporters) are on the rows and importers (partners) are on the columns)

        % Check that every country has some data
        if sum(sum(X) + sum(X') + sum(M) + sum(M') + P_common{1}' == 0) ~= 0
            error('A country with no import, export or production data is considered.')
        end

    % Extract bilateral trade data where both partners report trade
    M_match = M;
    M_match(X'==0)=0;

    X_match = X;
    X_match(M'==0)=0;

    % Similarity measures
    S_M = 1 - abs(X_match-M_match')./(X_match+M_match');
    S_M(isnan(S_M)) = 0;
    S_X = S_M';
    
    % Shares
    Sh_X = X_match./sum(X_match,2); % each row should sum to 1
    Sh_X(isnan(Sh_X)) = 0;
    Sh_M = M_match./sum(M_match,2); % each row should sum to 1
    Sh_M(isnan(Sh_M)) = 0;
    
    % Shares-weighted similiarity measures
    S_bar_M = sum(Sh_M.*S_M,2);
    S_bar_X = sum(Sh_X.*S_X,2);
    
    % Number of mismatches 
    m_M = sum(M==0 & X'>0,2); % number of countries for which exports to country i are not recorded by the alledged importer
    n_M = sum(X'>0,2);        % number of countries for which exports to country i are recorded by exporter
    
    m_X = sum(X==0 & M'>0,2); % number of countries for which imports from country i are not recorded by the alledged exporter
    n_X = sum(M'>0,2);        % number of countries for which imports from country i are recorded by importer
    
    % Trade data availability indices for imports (M) and exports (X)
    TDAI_M = 100*(1 - m_M./n_M);
    TDAI_X = 100*(1 - m_X./n_X);
    
    % Trade data quality indices for imports (M) and exports (X)
    TDQI_M = S_bar_M.*TDAI_M;
    TDQI_X = S_bar_X.*TDAI_X;
    
    % Define reconciled trade matrix by choosing the data source with
    % the highest TDQI
    T_3 = M'.*(TDQI_X<TDQI_M') + X.*(TDQI_X>=TDQI_M'); % rows are exporters and columns are importers
    P_3 = P_common{1}; % the production vectors with common reference should be identical
    
    % Check that each entry of the reconciled trade matrix is either
    % an export or an import value
    if any( any( T_3 ~= X & T_3 ~= M' ) )
        error('There is an entry of the reconciled trade matrix is neither an export value nor an import value.')
    end

    T_common{3} = T_3;
    cc_common = {cc,cc,cc};

    % Delete countries that have zero reconciled data
    idx = sum(T_3,1)' == 0 & sum(T_3,2) == 0 & P_3 == 0; % incides of countries that have zero reconciled data
    T_3(idx,:)=[];
    T_3(:,idx)=[];
    P_3(idx)=[];
    cc(idx) = [];

    % Append to T and P
    T_rec  = sparse(T_3);
    P_rec  = sparse(P_3);
    cc_rec = cc;

end