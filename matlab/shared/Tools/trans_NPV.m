function scaled_NPV = trans_NPV(NPV, meanNPV, stdNPV)
    scaled_NPV = (NPV - meanNPV) / stdNPV;
end