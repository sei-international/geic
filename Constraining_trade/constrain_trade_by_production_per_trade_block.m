function [P,T,country_idx,report] = constrain_trade_by_production_per_trade_block(P,T_un,tol_trade)
% Function to generate a trade matrix that is constrained by the
% production vector via the inequality Imports + Production <= Exports.
% Countries represented in the input data that have Domestic Material Input
% (DMI = Imports + Production) below a specified threshold are deleted. As
% are countries that exist in trade blocks for which there is non-zero
% trade data but no production data. Numeric indices of the remaining
% countries, with respect to the input data, are also given as an output.
% Date: 10/07/2023

% Inputs
%{
P    - num_countries x 1 double; vector of production values
T_un - num_countries x num_countries double; trade matrix such that rows are 
       exporters and columns are importers (transpose of Kastner (2011))
tol_trade - 1 x 1 double; absolute trade threshold, below which trade
            values are deleted from the input data
%}

% Outputs
%{
P - num_countries_reduced x 1 double; production vector with possibly fewer
    entries than the given production vector
T - num_countries_reduced x num_countries_reduced double; balanced re-exports matrix such that 
    columns are importers and rows are exporters (transpose of Kastner (2011))
country_idx - num_countries_reduced x 1 double; ordered numeric indices of 
              countries to which the dimensions of the re-export matrix 
              correspond, with reference to the input data
report      - 1 x 11 table; report on function execution
%}

    %% Record input data and initialise report variables
    T_un_0 = T_un;
    T_tot_0 = sum(T_un_0,'all'); % total trade
    
    % Initialise report variables
    data_is_consistent_after_reduction = true; % report if data is balanced (possibly after removal of countries)
    percentage_of_trade_not_used = 0; trade_not_used_tonnes = 0; num_countries_deleted = 0; % report how much trade has been deleted
    num_trade_blocks = 1; num_producing_trade_blocks = 1; total_trade_cannot_be_conserved = {false}; % report number of trade blocks, number of producing trade blocks, and which ones conserve total trade

    %% Remove any trade values from initial data set that fall below a given threshold
    T_un(T_un<tol_trade)=0;

    %% Iteratively remove all countries whose domestic material input (DMI) is below a specified threshold
    % If a country has zero DMI, then delete it from the data. This may 
    % result in other countries having zero DMI, e.g. if the only country 
    % they import from has zero DMI, so iterate until all remaining 
    % countries have positive DMI.

    % Set dmi threshold (NB: 1e-3 tonnes is a kilogram)
    tol_dmi = 1e-2;

    % Calcuate dmi
    imp = sum(T_un,1)'; % imports
    dmi = imp + P;      % dmi

    % Number of countries with dmi below the given tolerance
    z = sum(dmi <= tol_dmi);
        
    % Initialise numeric country indices
    n_0 = numel(P);      % number of countries in the input data
    country_idx = 1:n_0; % numeric country indices

    % Iteratively delete countries with dmi below the given threshold
    while z>=1
        
        % Logical indices of countries that have dmi below the given threshold
        zero_dmi = (dmi <= tol_dmi);

        % Remove data corresponding to countries that have dmi below the given threshold
        P(zero_dmi) = [];
        T_un(zero_dmi,:) = [];
        T_un(:,zero_dmi) = [];

        % Delete numeric indices of countries with zero dmi from this list
        country_idx(zero_dmi) = [];
        
        % Recalculate dmi
        imp = sum(T_un,1)'; % imports
        dmi = imp + P;      % dmi

        % Number of countries with dmi below the given tolerance
        z = sum(dmi <= tol_dmi); 

    end

    %% If total remaining trade is zero, end function run
    % Number of remaining countries
    n = size(T_un,1);

    % Total remaining trade
    T_tot = sum(T_un,'all');

    if sum(T_un,'all')==0
        % Number of countries that have been deleted
        num_countries_deleted = n_0 - n;
        
        % If no countries have been deleted, then there must have been no
        % initial trade data so there are no trade blocks
        if num_countries_deleted == 0
            num_trade_blocks = 0;
        end

        % Calculate the quantity and percentage of trade that is not used
        trade_not_used_tonnes = T_tot_0 - T_tot;
        percentage_of_trade_not_used = 100*trade_not_used_tonnes/T_tot_0;

        % Make the report table
        unbiased_initialisation = {false};
        report = table(data_is_consistent_after_reduction,percentage_of_trade_not_used,trade_not_used_tonnes,num_countries_deleted,... % report how much trade has been deleted
                       num_trade_blocks,num_producing_trade_blocks,total_trade_cannot_be_conserved,... % report number of trade blocks and which ones conserve total trade
                       unbiased_initialisation); % report the initialisation used in the constrained minimisation algorithm
        
        % Set the constrained trade matrix
        T = T_un;

        return
    end

    %% Sort the input data by trade blocks and remove any non-producing trade blocks    
    % Get sorted trade matrix and production vector, new order of 
    % countries, and the number of countries belonging to each trade block.
    % Trade blocks fall into one of three categories:
    %   1. blocks with trade but no production;
    %   2. producing trade blocks;
    %   3. blocks with no trade.
    % The final output of the function sort_into_trade_blocks is a 3 x 1 
    % cell array. Each cell contains a vector of the sizes of trade blocks
    % in the three respective categories. The trade matrix and production
    % vector are arranged accordingly.
    [T_un,P,ctr_order,sz_trd_blk] = sort_into_trade_blocks(T_un,P);
    
    % Reorder numeric country indices
    country_idx = country_idx(ctr_order);

    % Remove countries belonging to trade blocks that have trade data but 
    % no production data
    num_t_no_p = sum(sz_trd_blk{1}); % number of countries that are in trade blocks with no production

    if num_t_no_p>0
        T_un(1:num_t_no_p,:) = [];
        T_un(:,1:num_t_no_p) = [];
        P(1:num_t_no_p) = [];
        country_idx(1:num_t_no_p) = [];
    end

    %% If total remaining trade is zero, end function run
    % Number of remaining countries
    n = size(T_un,1);

    % Total remaining trade
    T_tot = sum(T_un,'all');

    if T_tot == 0
        % Number of countries that have been deleted (if this loop is
        % entred then this number must be positive
        num_countries_deleted = n_0 - n;

        % Calculate the quantity and percentage of trade that is not used
        trade_not_used_tonnes = T_tot_0 - T_tot;
        percentage_of_trade_not_used = 100*trade_not_used_tonnes/T_tot_0;

        % Make the report table
        unbiased_initialisation = {false};
        report = table(data_is_consistent_after_reduction,percentage_of_trade_not_used,trade_not_used_tonnes,num_countries_deleted,... % report how much trade has been deleted
                       num_trade_blocks,num_producing_trade_blocks,total_trade_cannot_be_conserved,... % report number of trade blocks and which ones conserve total trade
                       unbiased_initialisation); % report the initialisation used in the constrained minimisation algorithm
        
        % Set the constrained trade matrix
        T = T_un;

        return
    end

    %% Next, check if data is balanced, and if it is not then attempt to constrain trade by production
    exp = sum(T_un,2);  % total exports per country
    imp = sum(T_un,1)'; % total imports per country
    dmi = P + imp;      % DMI per country

    dmi_less_exp = dmi - exp; % total DMI minus exports per country
    
    data_is_consistent_after_reduction = min(full(dmi_less_exp))>=0;

    if data_is_consistent_after_reduction
        % If the data is balanced, set the output
        T = T_un;
        unbiased_initialisation = {false};
    elseif sum(exp>0) == 1
        % If there is only one exporting country and the trade data is not
        % already constrained by the production data, then any trade data
        % that preserves the total traded quantity also violates the
        % production constraint. Hence, this case must be dealt with
        % separately. If q is non-trivial row of exports, and prod is the 
        % corresponding production value then the unique minimiser of the 
        % Kullback-Leibler divergence given q, subject to the constraint 
        % that total exports do not exceed production, is the vector 
        % prod*q/sum(q), which is proportional to q and whose sum is equal
        % to the production value. Indeed, since there is only a single 
        % constraint, it can easily be checked that this the unique 
        % minimiser of the corresponding Lagrangian function. 
        % Thus, there is no need to run fmincon.
        
        % Logical index of unique trading country
        idx_ctry = exp>0;          

        % Extract and rescale row of exports of unique trading country
        T_un_ctry = T_un(idx_ctry,:);                       % extract
        T_ctry = T_un_ctry*(P(idx_ctry)/sum(T_un_ctry));    % rescale by production divided by exports

        % Set the output
        T = T_un;
        T(idx_ctry,:) = T_ctry;

        total_trade_cannot_be_conserved = {true};
        unbiased_initialisation = {false};

    else

        % Constrain trade by production within each trade block, aiming to
        % conserve total trade within each block
        sz_prod_trd_blks = sz_trd_blk{2};            % vector of sizes of producing trade blocks, which now appear first in the trade matrix and production vector
        num_prod_trd_blks = numel(sz_prod_trd_blks); % number of producing trade blocks: note that if this loop has been entred then this must be greater than 0
        
        ctr_count = 0; % initialise count of countries in producing trade blocks
        T = zeros(size(T_un)); % initialise balanced trade matrix

        for k = 1:num_prod_trd_blks
            
            % Get the size of the trade block
            sz_prod_trd_blk = sz_prod_trd_blks(k);

            % Extract trade and production
            idx = (1:sz_prod_trd_blk) + ctr_count;
            T_un_k = sparse(T_un(idx,idx)); % trade matrix for k-th producing trade block
            P_k = sparse(P(idx));           % producting vector for k-th producing trade block

            % Check if trade in block k is constrained by production
            exp_k = sum(T_un_k,2);  % total exports per country
            imp_k = sum(T_un_k,1)'; % total imports per country
            dmi_k = P_k + imp_k;      % DMI per country
            dmi_less_exp_k = dmi_k - exp_k; % total DMI minus exports per country
            block_k_is_balanced = min(full(dmi_less_exp_k))>=0;

            % Compute constrained trade matrix for the trade block and 
            % assign to the appropriate entries of the full trade matrix
            if block_k_is_balanced
                T_k = T_un_k;
                tot_exp_non_cons_k = false;
                T(idx,idx) = T_k;
                unbiased_initialisation_k = false;
            else
                % Make a choice of initial condition in the constrained
                % minimisation: if exports for any country exceed 0.1 times
                % the dmi in that country, then the given data are not
                % close to satisfying the constraints, so use an unbiased
                % initialisation
                if min(dmi_less_exp_k./dmi_k)<-0.1
                    unbiased_initialisation_k = true;
                else
                    unbiased_initialisation_k = false;
                end
                [T_k,tot_exp_non_cons_k] = constrain_trade_block_by_production(P_k,T_un_k,tol_dmi,unbiased_initialisation_k);
                T(idx,idx) = T_k;
            end
            % Record if total exports are conserved or not
            tot_exp_non_cons(k) = tot_exp_non_cons_k;

            % Record if unbiased initialisation has been used or not
            unbiased_initialisation(k) = unbiased_initialisation_k;

            % Update country count
            ctr_count = max(idx);
    
        end

        % Make T a sparse matrix, and record the trade blocks for which
        % total trade cannot be conserved
        T = sparse(T);
        total_trade_cannot_be_conserved = {tot_exp_non_cons};
        unbiased_initialisation = {unbiased_initialisation};
                
    end

    %% Set the report
    % Number of remaining countries
    n = size(T,1);

    % Number of countries that have been deleted
    num_countries_deleted = n_0 - n;
    
    % Calculate the quantity and percentage of trade that is not used
    T_tot = sum(T,'all'); % total remaining trade
    trade_not_used_tonnes = T_tot_0 - T_tot;
    percentage_of_trade_not_used = 100*trade_not_used_tonnes/T_tot_0;

    report = table(data_is_consistent_after_reduction,percentage_of_trade_not_used,trade_not_used_tonnes,num_countries_deleted,... % report how much trade has been deleted
                       num_trade_blocks,num_producing_trade_blocks,total_trade_cannot_be_conserved,... % report number of trade blocks and which ones conserve total trade
                       unbiased_initialisation); % report the initialisation used in the constrained minimisation algorithm
        
end

function [T,total_exports_cannot_be_conserved] = constrain_trade_block_by_production(P,T,tol_dmi,unbiased_initialisation)

% Function to solve the following constrained minimisation problem:
%
%   Minimise the Kullback-Liebler divergence given a trade matrix T, 
%   over all trade matrices such that the corresponding DMI does not exceed
%   exports in each country, and, if feasible, the total trade is
%   conserved.

    % Record whether or not the total DMI in exporting countries exceeds
    % the total exports. This is a necessary condition for feasibility 
    % of the standard constrained minimisation problem defined below.
    % If the condition is not satsified, the equality constraint is
    % relaxed.
    exp = sum(T,2);  % total exports per country
    imp = sum(T,1)'; % total imports per country
    dmi = P + imp;      % DMI per country

    idx_exp = exp>0;
    exp_tot = sum(exp);              % total exports
    dmi_tot_exp = sum(dmi(idx_exp)); % total DMI in exporting countries

    if dmi_tot_exp < exp_tot
        total_exports_cannot_be_conserved = true;
    else
        total_exports_cannot_be_conserved = false;
    end

    n = size(T,1); % number of countries in reduced unbalanced data set

    % Arrange export data into a vector: each successive subvector of
    % length n is a column of exports in the trade matrix
    q_un_full = T(:);           

    %% Define constraints and solution bounds
    % Set the constraint tolerance. Since the MATLAB function fmincon, 
    % which is used in this code, uses absolute tolerances rather than 
    % relative tolerances, it is important that the constraint tolerance is
    % less than the dmi tolerance. Otherwise it is possible to satisfy all 
    % constraints to the given tolerance while there exists a country whose
    % dmi is a small percentge of its exports
    if tol_dmi==0
        tol_cm = 1e-3;
    else
        tol_cm = 0.5*tol_dmi;
    end

    % Create matrix A defining the inequality constraint 'production + imports >= exports'
    % Matrix to pick out imports
    i = repmat(1:n,n,1);
    i = i(:);    % row indices: 1 ... 1 2 ... 2 .... n .... n
    j = 1:n^2;   % column indices: 1 2 3 4 ... n^2
    
    A_I = sparse(i,j,ones(n^2,1),n,n^2);

        % Check
        I_tot_vec = A_I*q_un_full;
        I_tot = sum(T,1)';
        if max(abs(I_tot_vec-I_tot))>1e-12
            warning('Imports constraint matrix is not correctly encoded')
        end
    
    % Matrix to pick out exports
    j = repmat(1:n,n,1);
    k = n*(0:n-1); % 0 n 2n 3n ... n(n-1)
    j = j+k';      
    j = j(:);      % column indices 1 n+1 2n+1 ... n(n-1)+1 | 2 n+2 2n+2 ... n(n-1)+2 | ... | n n+n 2n+n ... n(n-1)+n
    
    A_E = sparse(i,j,ones(n^2,1),n,n^2);

        % Check
        E_tot_vec = A_E*q_un_full;
        T_tot = sum(T,2);
        if max(abs(E_tot_vec-T_tot))>1e-12
            warning('Exports constraint matrix is not correctly encoded')
        end

    % Define inequality constraints matrix
    A_1 = A_E - A_I; % This encodes: Exports - Imports <= Production, i.e., Exports <= DMI
    
    tol_ratio_cm_dmi = tol_cm/tol_dmi;
    A_2 = - tol_ratio_cm_dmi*A_I;     % This encodes: - Imports <= Production - tol_dmi, i.e., dmi>= tol_dmi

    A = [A_1;A_2];
%}

    % Define bound as being 1 tonnes smaller than production vector, 
    % where production is more than 1, so
    % that solution satisfies strict inequality 'production + imports >
    % exports'.
    k = tol_cm + 1e-2*tol_dmi;
    b_1 = P - k*(P>1);
    b_2 = tol_ratio_cm_dmi*P - 2*tol_cm;
    b = [b_1;b_2];
%}

    % Equality constraints matrix A_eq and bounds b_eq
    % Contraint on total exported quantity 
    A_eq = ones(1,n^2);
    b_eq = sum(T,'all');
    
    %% Set up and solve constrained minimisation problem

    % Reduce dimension of the problem by removing dimensions
    % corresponding to non-existent trading relationships (this is 
    % enforced by using the Kullback-Leibler divergence)  
    idx_0 = (q_un_full<1e-6);
    q_un = q_un_full;
    q_un(idx_0)=[];
    A(:,idx_0)=[];
    A_eq(:,idx_0)=[];

    switch nargin
        case 3
            unbiased_initialisation = false;
    end

    if unbiased_initialisation
        q_0 = ones(size(q_un));
    else
        q_0 = q_un;
    end

    % If total exports cannot possibly be conserved, do not apply an
    % equality constraint on the export total...
    if total_exports_cannot_be_conserved
        A_eq = [];
        b_eq = [];
    
        lb = [];
        [q,~,tol_in,tol_eq] = min_KL_primal(q_un,A,b,A_eq,b_eq,q_0,lb,tol_cm);
    % ... otherwise, apply equality constraint that conserves export
    % total.
    else
        lb = [];
        [q,~,tol_in,tol_eq] = min_KL_primal(q_un,A,b,A_eq,b_eq,q_0,lb,tol_cm);
    end

    q_full = q_un_full;
    q_full(~idx_0) = q;
    T = reshape(q_full,n,n);

end