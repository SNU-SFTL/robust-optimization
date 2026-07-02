function B_brine = B_brine(T,P,m_NaCl)
% T, Temperature R
% P, Pressure psi
% m, molality mol Nacl/kg H2O

rhow_std = brine_density(519.67,14.696,m_NaCl);
B_brine=rhow_std/brine_density(T,P,m_NaCl);

end

