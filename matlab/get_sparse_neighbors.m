function [ i j di dj dir sidx num_nnz ] = get_sparse_neighbors(G)

    connected_faces = all(logical(G.faces.neighbors),2);

    tmp_idx_connected = double(G.faces.neighbors(connected_faces,:));
    tmp_fc = G.faces.centroids(connected_faces,:);
    tmp_face_tag =[ rldecode(1 : G.cells.num,diff(G.cells.facePos), 2).' G.cells.faces];
    tmp_face_tag(tmp_face_tag(:,3) == 1 | tmp_face_tag(:,3) == 2,3) = 0;
    tmp_face_tag(tmp_face_tag(:,3) == 3 | tmp_face_tag(:,3) == 4,3) = 1;
    tmp_face_tag(tmp_face_tag(:,3) == 5 | tmp_face_tag(:,3) == 6,3) = 2;
    tmp_dir_face = zeros(G.faces.num,1);
    tmp_dir_face(tmp_face_tag(:,2)) = tmp_face_tag(:,3);
    tmp_dir_face = tmp_dir_face(connected_faces);
    
    i1 = tmp_idx_connected(:,1);
    j1 = tmp_idx_connected(:,2);
    di1 = sqrt(sum((G.cells.centroids(i1,:) - tmp_fc).^2,2));
    dj1 = sqrt(sum((G.cells.centroids(j1,:) - tmp_fc).^2,2));
    dir1 = tmp_dir_face;

    i2 = tmp_idx_connected(:,2);
    j2 = tmp_idx_connected(:,1);
    di2 = sqrt(sum((G.cells.centroids(i2,:) - tmp_fc).^2,2));
    dj2 = sqrt(sum((G.cells.centroids(j2,:) - tmp_fc).^2,2));
    dir2 = tmp_dir_face;
    
    ijd = [i1 j1 di1 dj1 dir1; i2 j2 di2 dj2 dir2];
    clear i1 j1 di1 dj1 i2 j2 di2 dj2 dir1 dir2
    
    ijd = sortrows(ijd,[1 2]);
    N = sparse(ijd(:,1),ijd(:,2),ijd(:,3),G.cells.num,G.cells.num);
    num_nnz = int32(full(sum(logical(N),2)));
    sidx = zeros(size(num_nnz));
    sidx(1) = 1; sidx(2:end) = num_nnz(1:end-1);
    sidx = cumsum(sidx);

    clear N
    
    ijd(:,1) = ijd(:,1) - 1;
    ijd(:,2) = ijd(:,2) - 1;
    sidx = int32(sidx - 1);

    i = int32(ijd(:,1));
    j = int32(ijd(:,2));
    di = ijd(:,3);
    dj = ijd(:,4);
    dir = int32(ijd(:,5));
end
