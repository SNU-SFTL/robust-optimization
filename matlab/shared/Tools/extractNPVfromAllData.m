function NPV = extractNPVfromAllData(all_ij, all_NPV, ij)
    NPV = zeros(size(ij, 1), 1);
    for m = 1:size(ij, 1)
        NPV(m) = all_NPV(all_ij(:,1) == ij(m, 1) & all_ij(:,2) == ij(m, 2));
    end
end