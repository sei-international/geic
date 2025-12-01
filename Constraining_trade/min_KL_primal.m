function [x_min,val_min,tol_in,tol_eq] = min_KL_primal(y,A,b,Aeq,beq,x_0,lb,tol)
% Function to minimise the Kullback-Leibler divergence given y over all x
% satisfying the linear equality constraints A*x<=b and Aeq*x = beq.
% 10/07/23

% Inputs
%{
    x0 - n x 1 initial condition
    y  - n x 1 prior
    A   - m_1 x n inequality constraint matrix
    b   - m_1 x 1 inequality constraint bounds
    Aeq - m_2 x n equality constraint matrix
    beq - m_2 x 1 equality constraint bounds
    tol - tolerance for solver
%}

% Example/Check
%{

m = 2;   % number of constraints
n = 10*m; % number of real variables over which to minimise

y=rand(n,1);
A = rand(m,n);
b = rand(m,1);

Aeq = rand(m,n);
beq = rand(m,1);

x_0 = rand(n,1);
lb = zeros(n,1);

tol = 1e-6;

[x_min,val_min,tol_in,tol_eq] = min_KL_primal(y,A,b,Aeq,beq,x_0,lb,tol);

%}

    primal_fun = @(x)get_primal_fun(x,y); % first output is value, second output is gradient
        
        options = optimoptions('fmincon','Algorithm','interior-point',...
            'SpecifyObjectiveGradient',true,... % pass gradient
            'HessianFcn',@get_primal_H,...   % pass Hessian
            'StepTolerance',1e-6*tol,...
            'OptimalityTolerance',tol,...
            'ConstraintTolerance',tol,...
            'Display','none');   
    
    [x_min,val_min] = fmincon(primal_fun,x_0,A,b,Aeq,beq,lb,[],[],options);
    
    if ~isempty(A) && ~isempty(b)
        tol_in = max(A*x_min-b);
    else
        tol_in = NaN;
    end

    if ~isempty(Aeq) && ~isempty(beq)
        tol_eq = max(abs(Aeq*x_min-beq));
    else
        tol_eq = NaN;
    end

end

%% Primal objective function, gradient and Hessian

function [val,grad] = get_primal_fun(x,y)
% Kullback-Leibler divergence of x given y: value, gradient.
val = sum(x.*log(x./y));
grad = log(x./y) +1;

end

function H = get_primal_H(x,lambda)
% Hessian of Kullback-Leibler divergence of x given (arbitrary) y.
H = diag(1./x);

end