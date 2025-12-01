function [T_sorted,P_sorted,ctr_idx,sz_trd_blk] = sort_into_trade_blocks(T,P)
% Function that sorts given trade and production data into trade blocks.
% Trade blocks fall into one of three categories:
%   1. blocks with trade but no production;
%   2. producing trade blocks;
%   3. blocks with no trade.
% The trade matrix and production vector are arranged in this order.

% Inputs
%{
T - num_countries x num_countries double; trade matrix
P - num_countries x 1 double; production vector
%}

% Outputs
%{
T_sorted   - num_countries x num_countries double; sorted block diagonal trade matrix
P_sorted   - num_countries x 1 double; sorted production vector 
ctr_idx    - num_countries x 1 double; given the numeric indices of 
             countries, as represented in the input data, this is an 
             ordered list of these indices corresponding to the ordering of 
             the sorted data 
sz_trd_blk - 1 x 3 cell array; each cell corresponds to a category of trade 
             block, as listed above, and contains a vector of trade block
             sizes, the order of which is consistent with all other outputs
%}

    % Numeric indices of countries represented in the input data
    n = numel(P);
    ctr_all = (1:n)';

    % Split the trade network into connected components, excluding 
    % countries that do not have trade data
    [i,j] = find(T);                    % rows i and columns j such that T(i,j) is non-zero
    cc = get_connected_components(i,j); % cell array: each cell contains numeric indices of a connected component of the trade network

    % Extract data of countries that have production data but have no trade data
    ctr_no_t = ctr_all(sum(T,1)' == 0 & sum(T,2) == 0); % numeric indices of countries with no trade
    P_no_trade = P(ctr_no_t);
    T_no_trade = T(ctr_no_t,ctr_no_t);

    % Create sorted production vector block diagonal trade matrix
    T_blocks_trade_no_prod = {}; % cell array to store trade data of non-producing trade blocks
    P_blocks_trade_no_prod = {}; % cell array to store production data of non-producing trade blocks
    ctr_t_no_p = [];             % empty double to store numeric indices of countries in non-producing trade blocks

    T_blocks_prod_trade = {};    % cell array to store trade data of producing trade blocks
    P_blocks_prod_trade = {};    % cell array to store production data of producing trade blocks
    ctr_p_t = [];                % empty double to store numeric indices of countries in producing trade blocks

    for k = 1:numel(cc) % for each connected component of the trade network...
        
        % Extract numeric indices of the k-th connected component
        c = cc{k};
        
        % Check if the connected component has producing countries
        if sum(P(c)) == 0
            T_blocks_trade_no_prod{end+1} = T(c,c);
            P_blocks_trade_no_prod{end+1} = P(c);
            ctr_t_no_p = [ctr_t_no_p;c];
        else
            T_blocks_prod_trade{end+1} = T(c,c);
            P_blocks_prod_trade{end+1} = P(c);
            ctr_p_t = [ctr_p_t;c];
        end

    end

    T_sorted = blkdiag(T_blocks_trade_no_prod{:},T_blocks_prod_trade{:},T_no_trade);
    P_sorted = cat(1,P_blocks_trade_no_prod{:},P_blocks_prod_trade{:},P_no_trade);
    ctr_idx  = [ctr_t_no_p;ctr_p_t;ctr_no_t];

    % Record, in order, the size of each trade block
    sz_trd_blk = {cell2mat(cellfun(@(x)numel(x),P_blocks_trade_no_prod,'UniformOutput',false)),... % sizes of trade blocks with trade but no production
        cell2mat(cellfun(@(x)numel(x),P_blocks_prod_trade,'UniformOutput',false)),... % sizes of trade blocks with trade but no production
        numel(P_no_trade)}; % number of countries with no trade

end