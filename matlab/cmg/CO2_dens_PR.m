function [density] = CO2_dens_PR(T,P)
% T, Temperature R
% P, Pressure psi
    
    T = T*5/9; % Rankine to kelvin
    P = P/14.504; % psi to bar
 
    Tc = 304.2;   %Critical Temperature for the 1st and 2nd Component
    Pc = 73.7646;   %Critical Pressure 
    w = 0.225;    %Accentric Factor 
  

    [Vm,~,~] = purfunpr(P,T,Pc,Tc,w);
    density = 44.01/Vm;
   
end

