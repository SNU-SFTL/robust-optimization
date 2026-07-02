function [den_aqu] = brine_density(T,P,m)
% chrome-extension://efaidnbmnnnibpcajpcglclefindmkaj/https://pubs.acs.org/doi/pdf/10.1021/je60044a016
% Rowe-Chou, 1970, Pressure-Volume-Temperature-ConcentrationRelationof AqueousNaCISolutions
% T	=	Temperature in Kelvin (range of applicability 273.15 - 423.15)
% P	=	Brine pressure (kgf/cm2) (range of applicability 1 - 350 (4978 psi))
% m =   molality of NaCl, mol/kg H20

T = T*5/9; % Rankine to kelvin
P = P/14.223; % psi to kgf/cm2
w_s = (m*58.44/10^3)/(1 + m*58.44/10^3); % weight fraction

A	=	5.916365 - 0.01035794*T + 0.9270048*10^-5*T^2 - 1127.522/T + 100674.1/T^2;
B	=	0.5204914*10^-2 - 0.10482101*10^-4*T + 0.8328532*10^-8*T^2 - 1.1702939/T + 102.2783/T^2;
C	=	0.118547*10^-7 - 0.6599143*10^-10*T;
D	=	-2.5166 + 0.0111766*T - 0.170552*10^-4*T^2;
E	=	2.84851 - 0.0154305*T + 0.223982*10^-4*T^2;
F	=	-0.0014814 + 0.82969*10^-5*T - 0.12469*10^-7*T^2;
G	=	0.0027141 - 0.15391*10^-4*T + 0.22655*10^-7*T^2;
H	=	0.62158*10^-6 - 0.40075*10^-8*T + 0.65972*10^-11*T^2;
V_b = A - B*P - C*P^2 + D*w_s + E*w_s^2 - F*P*w_s - G*P*w_s^2 - 0.5*H*P^2*w_s; % specific mass volume of brine, cm3/g
den_aqu = 10^3/V_b; % density of brine, kg/m3 




end

