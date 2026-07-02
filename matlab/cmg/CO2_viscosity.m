function viscosity = CO2_viscosity(rho,T)
    % https://aip.scitation.org/doi/full/10.1063/1.4977429
    % Laesecke, A., &amp; Muzny, C. D. (2017). Reference correlation for the viscosity of carbon dioxide. Journal of Physical and Chemical Reference Data, 46(1), 013107. https://doi.org/10.1063/1.4977429 
        
    % viscosity in Pa s
    
    Tt = 216.592; % K triple point temperature
    rhotLiquid = 1178.53; % kg/m3 liquid density at triple point       
    RM = 8.314510; % J/(mol K) molar gas constant

    % constants from Table 2
    a = [1749.354893188350 -369.069300007128 5423856.34887691 -2.21283852168356 -269503.247933569 73145.021531826 5.34368649509278];
    % zero density eta according to Eq. (4)
    eta_0 = 1.0055*sqrt(T) / (a(1) + a(2)*T^(1/6) + a(3)*exp(a(4)*T^(1/3))+ ( a(5)+a(6)*T^(1/3) )/( exp(T^(1/3)) ) + a(7)*sqrt(T));

    %constants from Table 3
    b0 = -19.572881;
    b = [219.73999 -1015.3226 2471.0125 -3375.1717 2491.6597 -787.26086 14.085455 -0.34664158];
    t = [0.25 0.5 0.75 1 1.25 1.5 2.5 5.5];
    % other constants
    e_kb = 200.760; % K - energy scaling parameter            
    Na = 6.02214085774e23; % 1/mol - Avogadro constant
    M = 44.0095e-3; % kg/mol - molar mass of CO2
    s = 0.378421; % nm - length scaling parameter
    % linear-in-density viscosity coefficient according to Eq. (5)
    % and (6)
    B = b0 + sum(b./(T./e_kb).^t, 2);
    eta_l = eta_0.*B*s^3*Na/M*1e-27;

    % constants from Table 8
    g = 8.06282737481277;
    c1 = 0.360603235428487;
    c2 = 0.121550806591497;
    % dimensioning factor according to Eq. (9)
    eta_tl = 1e3*rhotLiquid^(2/3)*sqrt(RM*Tt)/M^(1/6)/Na^(1/3);
    % residual viscosity according to Eq. (8)
    Tr = T/Tt;
    rhor = rho/rhotLiquid;
    eta_r = eta_tl*(c1*Tr.*rhor.^3 + (rhor.^2 + rhor.^g)./(Tr - c2));

    % background viscosity according to Eq. (10)
    viscosity = eta_0 + rho.*eta_l + eta_r;
    viscosity = viscosity*10^-3; %Pa s
end 


