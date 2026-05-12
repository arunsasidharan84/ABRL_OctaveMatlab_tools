function values = accs_computeconnvalues(connectStrength,chanPairs,nchans)
    % Convert to square matrix
    E = [chanPairs,connectStrength];
    C = zeros(nchans);
    C(sub2ind(size(C),E(:,2),E(:,1))) = E(:,3);
    C(sub2ind(size(C),E(:,1),E(:,2))) = E(:,3);
    C(logical(eye(size(C)))) = NaN;% Remove diagonal entries
        
    matrix = C;
    matrix(isnan(matrix)) = 0;
    
    
    values = nan(1,nchans);
    for c = 1:size(matrix,1)
        values(c) = nansum(matrix(c,:))/(size(matrix,2)-1);
    end
end