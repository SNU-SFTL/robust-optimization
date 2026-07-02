function backscaled_NPV = backtrans_NPV(scaled_NPV, meanNPV, stdNPV)
    backscaled_NPV = scaled_NPV * stdNPV + meanNPV;
end