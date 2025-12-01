function [R,country_idx,report] = get_re_export_matrix(T_un,P)
% This function takes a bilateral trade matrix, and a production vector, 
% and returns a re-export matrix. If the input data is inconsistent, in the
% sense that exports exceed combined production and imports in any country,
% then the trade data is constrained by production, before the re-exports
% matrix is calculated. This can result in the deletion of countries.
% The function returns numeric indices of countries that are not deleted.
% Date: 10/07/2023

% Inputs
%{
T_un - num_countries x num_countries double; bilateral trade matrix with
       rows as exporters and columns as importers (transpose of convention 
       used in Kastner et. al. (2011))
P    - num_countries x 1 double; production vector
%}

% Outputs
%{
R           - num_countries_reduced x num_countries_reduced double; re-exports matrix
              with rows as exporters and columns as importers (transpose of convention 
              used in Kastner et. al. (2011))
country_idx - num_countries_reduced x 1 double; ordered numeric indices of 
              countries to which the dimensions of the re-export matrix 
              correspond, with reference to the input data
report      - 1 x 16 table; report on function execution
%}

    %% Record inputs for reference
    P_0 = P;
    T_un_0 = T_un;
    n_0 = size(T_un_0,1); % number of countries represented in the input data

    %% Remove any diagonal elements of the trade matrix
    T_un = T_un - diag(diag(T_un));

    if sum(T_un,'all')==0
        %% If there is no trade, set the output
        % Define the re-exports matrix and country indices
        R = diag(P);
        country_idx = 1:n_0;

        % Set report variables (in a format that is consistent with the
        % other possible reports)
        flag = {'Re-export matrix well defined'};
        num_constraint_steps = 0;
        lower_trade_threshold = 0;

        data_is_consistent_after_reduction = true; percentage_of_trade_not_used = 0; trade_not_used_tonnes = 0; num_countries_deleted = 0;
        num_trade_blocks = 0; num_producing_trade_blocks = 0; total_trade_cannot_be_conserved = false;
        unbiased_initialisation = false;

        report_first = table(data_is_consistent_after_reduction,percentage_of_trade_not_used,trade_not_used_tonnes,num_countries_deleted,... % report how much trade has been deleted
                       num_trade_blocks,num_producing_trade_blocks,total_trade_cannot_be_conserved,... % report number of trade blocks and which ones conserve total trade
                       unbiased_initialisation); % report the initialisation and lower bounds used in the constrained minimisation algorithm

        report_latest = report_first;

    else
        %%  If there is trade, constrain trade by production and compute the re-exports matrix      
        % First, an attempt is made to constrain the given trade matrix by
        % the given production matrix. There are cases where this is
        % unsuccesful and the output violates the constraints upto a small
        % tolerance. In such cases, a threshold is set, and any values of
        % the previous output that fall below this threshold are deleted.
        % This new estimated trade matrix, with 'small' values removed, is
        % then used as the input data of the constraint routine. This
        % process is repeated with iteratively larger threshold values
        % until the output satisfies the constraints well enough for a
        % re-export matrix to be well defined. The number of iterations
        % used is given in the report.
        
        % Set an initial trade threshold
        tol_trade = 1e-4;

        % Attempt to constrain trade by production
        [P,T,country_idx,report_first] = constrain_trade_by_production_per_trade_block(P_0,T_un,tol_trade);
        report_latest = report_first;

        % Attempt to define (non-scaled) re-exports matrix
        exp = sum(T,2);  % total exports per country
        imp = sum(T,1)'; % total imports per country
        dmi = P + imp;   % domestic material input (dmi) per country
    
        T_hat = T./dmi;  % normalise trade matrix: divide rows (exports per country) by dmi
    
        lastwarn('');                         % reset the MATLAB warning state
        R = diag(P)/(eye(size(T_hat))-T_hat); % compute the re-exports matrix

        c = (dmi - exp)./dmi; % proportion of DMI that is not exported per country
        R = R*diag(c);        % rescale import columns of re-exports matrix by proportion of DMI that is not exported per country
        
            % Set report variables
            if report_first.data_is_consistent_after_reduction
                num_constraint_steps = 0;
            else
                num_constraint_steps = 1;
            end
        
            lower_trade_threshold = 0;

        l = 1; % counter for attempts to constrain data
        l_0 = Inf; % set a maximum number of attempts to constrain the data by increasing the trade threshold (if this is Inf - infinity - then the algorithm is guaranteed to converge, but may delete all trade data)

        % While the re-exports matrix is not well defined, or has negative 
        % values (this will be due to an individual trade value exceeding 
        % or equalling the dmi of the exporting country, resulting in an 
        % off diagonal entry of T_hat that is greater than or equal to 1), 
        % iteratively increase the trade treshold and recompute the 
        % re-exports matrix
        while (any(any(R<-1e-6)) | any(any(isnan(R))) | contains(lastwarn,'Matrix is close to singular or badly scaled.')) & l <= l_0
            
            % Number of attempts to constrain data
            l = l+1;
            
            % Increase trade threshold
            tol_trade = 10*tol_trade; 

            % Attempt to constrain trade by production
            [P,T,country_idx_iter,report_latest] = constrain_trade_by_production_per_trade_block(P,T,tol_trade);
            country_idx = country_idx(country_idx_iter); % re-define country indices 
                
            % Attempt to define re-exports matrix
            exp = sum(T,2);     % total exports per country
            imp = sum(T,1)';    % total imports per country
            dmi = P + imp;      % domestic material input (dmi) per country
        
            T_hat = T./dmi; % normalise trade matrix: divide rows (exports per country) by dmi

            lastwarn('');                         % reset the MATLAB warning state
            R = diag(P)/(eye(size(T_hat))-T_hat); % compute the (non-scaled) re-exports matrix

            c = (dmi - exp)./dmi; % proportion of DMI that is not exported per country
            R = R*diag(c);        % rescale import columns of re-exports matrix by proportion of DMI that is not exported per country

            num_constraint_steps = l;
            lower_trade_threshold = tol_trade;

        end

        % Some elements of R can end up being negative due to rounding errors. Set these to zero.
        R(R<0)=0;

        %% If the re-exports matrix has been determined, create a flag for the report
        % Initialise the flag
        flag = {};

        % Report if R has any NaN values
        if any(any(isnan(R)))
           flag = {'R ISNAN'};
           R = zeros(size(R));
        end
        
        % Report if the matrix used to define R has determinant
        % zero, or is close to singular or badly scaled
        if det(eye(size(T_hat))-T_hat) == 0    
            flag = {'DETERMINANT ZERO'};
        elseif contains(lastwarn,'Matrix is close to singular or badly scaled.') % if MATLAB warned that the matrix is singular, flag this
            flag = {'CLOSE TO SINGULAR'};
        end
        
        % Report if the re-exports matrix is well defined
        if isempty(flag)
            flag = {'Re-export matrix well defined'};
        end

        % Set report variables
        n = size(T,1);                   % number of countries represented in the output data
        num_countries_deleted = n_0 - n; % number of countries deleted when applying the constraints
        T_tot_0 = sum(T_un_0,'all');     % total trade reported in the input data

        trade_not_used_tonnes = sum(T_un_0,'all') - sum(T,'all');                     % absolute difference between quantity of trade data in the input and in the output
        percentage_of_trade_not_used = full(100*trade_not_used_tonnes/T_tot_0); % above as a percentage of the quantity of trade data in the input

    end

    % Calculate the total gain in production (this should be negligibly small)
    tot_production_gain = sum(R,'all')-sum(P_0,'all');

    % Calculate the maximum per country gain in production (this should be negligibly small)
    max_production_gain = max(sum(R,2)-P_0(country_idx));

    %% Set report
    report_con = report_first;

    report_con.percentage_of_trade_not_used = percentage_of_trade_not_used;
    report_con.trade_not_used_tonnes = trade_not_used_tonnes;
    report_con.num_countries_deleted = num_countries_deleted;
    report_con.total_trade_cannot_be_conserved = report_latest.total_trade_cannot_be_conserved;

    report = table(flag,tot_production_gain,max_production_gain,num_constraint_steps,lower_trade_threshold);
    report = [report,report_first];

end