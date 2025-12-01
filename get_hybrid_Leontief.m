function [L_hybrid,I] = get_hybrid_Leontief(R,L,x,Z,num_reg,num_sec,M_reg_conc,M_sec_conc)
% 25/04/23
% Inputs
%{
R - num_countries x num_countries double; balanced re-exports matrix 
    (output by get_re_export_matrix)

L - (num_sec*num_reg) x (num_sec*num_reg) double; MRIO Leontief matrix
x - (num_sec*num_reg) x 1 double; MRIO output vector
Z - (num_sec*num_reg) x (num_sec*num_reg) double; MRIO intermediate demand
    matrix

num_reg - 1x1 double; number of regions in MRIO
num_sec - 1x1 double; number of sectors in MRIO

M_reg_conc - num_country x num_reg double; regional concordance matrix:
             ij-th entry is 1 if country i belongs to region j and 0
             otherwise. (Output by get_reg_sec_conc.)
M_sec_conc - num_prod_sec x num_sec double; sector concordance matrix:
             each row correpsonds to a sector j to which production of the 
             given commodity is associated, and has j-th entry equal to the
             proportion of production associated to this sector.
             For a commodity whose production is linked to a single sector
             j, this is a row vector with j-th entry 1 and all others zero.
             (Output by get_reg_sec_conc.)
%}

% Outputs
%{
L_hybrid - num_countries x (num_sec*num_reg) double; hybridised Leontief
           matrix
I        - num_countries x (num_sec*num_reg) double; intensities matrix
           (tonnes/expenditure)
%}



    %% Catch errors
    if sum(M_sec_conc,'all')~=1
        error('Sum of all entries of M_sec_conc should be 1')
    end

    if any(sum(M_reg_conc,2)~=1)
        error('Row sums of M_reg_conc should be 1')
    end
    
    %% Compute hybridised Leontief matrix
    % Reshape Z matrix into 4-d array
    Z4d = zeros(num_sec,num_sec,num_reg,num_reg);    

    % Split Z into #sector x #sector blocks and store in a cell array
    % Z_cell such that Z_cell{i,j} contains a #region x #region matrix
    split = num_sec*ones(num_reg,1);
    Z_cell = mat2cell(Z,split,split);
    
    for i=1:num_reg
        for j=1:num_reg
            Z4d(:,:,i,j) = Z_cell{i,j};
        end
    end
    
    % Concord commodity to producing sector(s)
    Z4d = pagemtimes(full(M_sec_conc),Z4d); % #producing sectors x #sectors x #regions x #regions
    
    clear Z_cell split
    
    % Calculate proportional split across sectors of expenditure by each region on the producing sectors 
    Z_hat = Z4d./sum(Z4d,2); % #producing sectors x #sectors x #regions x #regions
    
    % When there is no expenditure, approximate using total output
    % proportions in purchasing region
    x_r = reshape(x,num_sec,num_reg); % total output reshaped: #sectors x #regions
    x_p = x_r./sum(x_r); % proportions of output by sector in each region: #sectors x #regions
    num_prod_sec = size(Z_hat,1);

    for i = 1:num_prod_sec
        idx = isnan(squeeze(sum(Z_hat(i,:,:,:),2))); % (region, region) combinations for which expenditure is zero (hence expenditure ratios are not well defined)
        for j = 1:num_reg
            for k = 1:num_reg
                if idx(j,k)
                    Z_hat(i,:,j,k) = x_p(:,k)';
                end
            end
        end
    end

        % check that proportions are proportions
        m1 = max(full(sum(Z_hat,[2,4])),[],'all');
        m2 = min(full(sum(Z_hat,[2,4])),[],'all');

        if abs(m1-num_reg)>1e-6
            error('Expenditure propotions not correctly calculated')
        elseif abs(m2-num_reg)>1e-6
            error('Expenditure propotions not correctly calculated')
        end

    
    % Concord reexport data and expenditure proportions: countries to regions
    E_reg_conc = full(R*M_reg_conc); % concord receiving countries to receiving regions; #countries x #regions
    
    Z_hat = permute(Z_hat,[3,4,1,2]);                    % #regions x #regions x #producing sectors x #sectors
    Z_hat_reg_conc = pagemtimes(full(M_reg_conc),Z_hat); % producing countries to producing regions; #countries x #regions x #producing sectors x #sectors
    
    % Compute export quantities matrix Q: elemt-wise-multiply the concorded re-export data and expenditure ratios
    sec_factors = permute(full(sum(M_sec_conc,2)),[2,3,1]); % factors for attribution of commodity to different sectors
    Q = E_reg_conc.*(sec_factors.*Z_hat_reg_conc); % #countries x #regions x #producing sectors x #sectors
    
    % Sum over producing sectors, if there are multiple
    num_prod_sec = size(Q,3);
    if num_prod_sec == 1
        Q = squeeze(Q);
        % If there is only one producing coutry, the line above also
        % squeezes out the country dimension. If this happens, replace it
        % using the MATLAB function permute
        if ndims(Q)==2
           Q = permute(Q,[3,1,2]);
        end
        Q = permute(Q,[1,3,2]);                         % #countries x #sectors x #regions
    else
        Q = permute(Q,[3,4,1,2]);                       % #producing sectors x #sectors x #countries x #regions
        Q = squeeze(sum(Q,1));                          % #sectors x #countries x #regions; sum over producing sectors
        Q = permute(Q,[2,1,3]);                         % #countries x #sectors x #regions
    end
    
    % Compute intensities: divide Q by x to obtain intensities I
    Q = reshape(Q,size(Q,1),size(Q,2)*size(Q,3));    % reshape Q into matrix with each #countries x #sectors block corresponding to a region of consumption; #countries x (#sectors x #regions)
    I = Q./x';                                       % divide each column of Q by the corresponding element of the row vector x' of outputs; #countries x (#sectors x #regions)
    I(isnan(I))=0;                                   % if the total output x(i) is zero (resulting in NaN entry of I) then set I(i) to zero.
    
    % Compute hybridised Leontief matrix as product of intensities matrix
    % and Leontief matrix
    L_hybrid = I*L; % #countries x #regions
    
end