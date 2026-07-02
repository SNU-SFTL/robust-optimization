function R2 = get_R2(True,Pred)
    R2 = 1 - sum((True - Pred).^2) / sum((True - mean(True)).^2);
end