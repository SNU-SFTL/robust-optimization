function R2 = fitlmAndGetR2(true,pred)
    linear_model = fitlm(true,pred);
    R2 = linear_model.Rsquared.Ordinary;
end