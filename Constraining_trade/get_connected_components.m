function cc = get_connected_components(i,j) 
% Given two lists of nodes, i and j, such that [i,j] is a list of edges of
% a graph, this function returns a cell array, cc, containing each
% connected component of the graph that has more than one node in it.

% Inputs
%{
i - num_edges x 1 double
j - num_edges x 1 double
%}

% Outputs
%{
cc - cell array
%}

    cc = {};
    k = 0;

    e = [i(:),j(:)];

    v = unique([i(:);j(:)]);

    u = v(1);

    while ~isempty(u)

        visited = u(1); % initialise visited
        queue = u(1);   % initialise queue
        
        k = k+1;

        while ~isempty(queue)
           
            % remove node from the queue
            w = queue(1); 
            queue(1) = [];
        
            % visit unvisited neighbours and push them into the queue
            e_w = sum(ismember(e,w),2) == 1; % logical indices of edges containing w
            n_u = setdiff(unique([e(e_w,1);e(e_w,2)]),visited); % unvisited neighbours of w
            queue = [queue;n_u];
    
            visited = [visited;n_u];
    
        end

        cc{k} = visited; % k-th connected component

        v = setdiff(v,visited);
        u = v;

    end

end