function str_kr = get_str_kr(p)
    Sw = linspace(p.Swcon,1-p.Soirw,17);
    So = 1 - Sw;
    Sl = linspace(p.Sorg+p.Swcon,1-p.Sgcon,17);
    Sg = 1 - Sl;
    Krw = p.Krwiro * ((Sw - p.Swcrit)./(1.0 - p.Swcrit - p.Soirw)).^p.Nw;
    Krow= p.Krocw  * ((So - p.Sorw  )./(1.0 - p.Swcon  - p.Sorw )).^p.Now;
    Krog= p.Krogcg*((Sl - p.Sorg  - p.Swcon)./(1.0 - p.Sgcon  - p.Sorg  - p.Swcon)).^p.Nog;
    Krg = p.Krgcl *((Sg - p.Sgcrit)./(1.0 - p.Sgcrit - p.Soirg - p.Swcon)).^p.Ng;
    str_kr = [];
    str_kr = sprintf('%sSWT\n',str_kr);
    for i = 1:length(Sw)
        str_kr = sprintf('%s\t%f\t%f\t%f\n',str_kr,Sw(i),Krw(i),Krow(i));
    end
    str_kr = sprintf('%sSLT\n',str_kr);
    for i = 1:length(Sl)
        str_kr = sprintf('%s\t%f\t%f\t%f\n',str_kr,Sl(i),Krg(i),Krog(i));
    end
end

