function [vm,Z,fug]=purfunpr(P,T,Pc,Tc,w)
%Constant Parameters
R=0.08206*1.01325; %Gas constant (L*bar/mol-K)
o=1+sqrt(2); %sigma parameter
e=1-sqrt(2); %epsilon parameter
om=0.07780; %omega parameter
c=0.45724; %psi parameter


%Solved Parameters
Tr=T./Tc;  %Reduced Temperature  
alpha=(1+((0.37464+(1.54226.*w)-(0.26992.*w.^2)).*(1-sqrt(Tr)))).^2;  %alpha Temperature
aa=alpha.*c.*(R.*Tc).^2./Pc;  %a*alpha for each component
b=om.*R.*Tc./Pc;  %Repulsion Parameter


%Calculate the roots of the molar volume
molarvol=roots([P (((e+o).*b.*P)-(P.*b)-(R.*T)) ...
((P.*o.*e.*b.^2)-(P.*(e+o).*b.^2)-((e+o).*R.*T.*b)+aa) -((P.*o.*e.*b.^3)+(R.*T.*o.*e.*b.^2)+(aa.*b))]); 
idx = molarvol == real(molarvol);
if sum(idx)>=2
   vm(1) = max(molarvol);
else
    vm(1)=molarvol(idx);%Store vm(1) as the molar volume of the vapor
end

Z=P.*vm(1)./(R.*T); %Define compressibility factor

%Simplify the fugacity coefficient equation
c1=vm(1)+((o).*b);
c2=vm(1)+((e).*b);

%Fugacity coefficient equation
fug=exp((Z-1) - (log((vm(1)-b).*P./(R.*T))) - (aa.*log(c1/c2)/(2.*sqrt(2).*b.*R.*T)));
   
end

