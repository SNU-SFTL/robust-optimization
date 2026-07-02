function [c_wells,inj_wells,mon_wells] = get_wells(G,layers,c_rocks,prj_case_name)
    if nargin < 4
        prj_case_name = 'first';
    end
    if strcmp(prj_case_name, '3D')
        ij_inj = [32,32];

        inj_wells = get_well_data(ij_inj,{'I1'},G,layers,c_rocks,175639,1115523.626790,1,0.05,0.9);
        inj_wells{1}.BHP = 30000;

        mon_wells = [];
        c_wells = {inj_wells{:}}';        
    else
        %ij_inj = [51,53;51,99];
        ij_inj = [64,64];

        %inj_wells = get_well_data(ij_inj,{'I1'},G,layers,c_rocks,175639,1115523.626790,1);
        inj_wells = get_well_data(ij_inj,{'I1'},G,layers,c_rocks,175639,1115523.626790,1,0.05,0.9);
        inj_wells{1}.BHP = 30000;

        mon_wells = [];
        %mon_wells = get_well_data([50 76;28 99;74 99],{'M1','M2','M3'},G,layers,c_rocks,175639,[0;0;0],[1;1;1]);
        %{
        mon_wells = get_well_data([51 83;47 99;59 99],{'M1','M2','M3'},G,layers,c_rocks,175638,[0;0;0],[1;1;1],ones(3,1)*0.05,ones(3,1)*0.9);
        mon_wells{1}.BHP = 30000;
        mon_wells{2}.BHP = 30000;
        mon_wells{3}.BHP = 30000;
        %}

        c_wells = {inj_wells{:}}';
    end
end

