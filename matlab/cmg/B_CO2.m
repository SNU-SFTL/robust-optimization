function  B_CO2 = B_CO2(T,P)
% T, Temperature R
% P, Pressure psi
    
    rhoco2_std = CO2_dens_PR(519.67,14.696);
    B_CO2=rhoco2_std/CO2_dens_PR(T,P);

    
end
