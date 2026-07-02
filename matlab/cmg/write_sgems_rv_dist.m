function S = write_sgems_rv_dist(fn,mean,std,name_dist)
    data = repmat((0.01:0.01:0.99)',1,4);
    data(:,4) = norminv(data(:,1),mean,std);
    S = sgems_write_pointset(fn,data,{'X','Y','Z','VALUE'},name_dist);
end
