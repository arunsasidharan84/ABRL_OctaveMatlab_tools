function similarity = cosineSimilarity(A, B)
% Calculates the cosine similarity between two vectors, A and B.
%
% The formula for cosine similarity is:
% (A . B) / (||A|| * ||B||)
% where:
% A . B is the dot product of vectors A and B.
% ||A|| is the L2 norm (magnitude) of vector A.
% ||B|| is the L2 norm (magnitude) of vector B.

    % Ensure vectors have the same length
    if length(A) ~= length(B)
        error('Vectors must have the same length.');
    end
    
    % Calculate the dot product
    dotProduct = dot(A, B);
    
    % Calculate the L2 norms (magnitudes)
    normA = norm(A);
    normB = norm(B);
    
    % Check for zero vectors to avoid division by zero
    if normA == 0 || normB == 0
        similarity = 0; % Or handle as an error, depending on the application
        return;
    end
    
    % Calculate the cosine similarity
    similarity = dotProduct / (normA * normB);
end