function lzc = accs_lempel_ziv_complexity(sequence)
    % Lempel-Ziv Complexity (LZC) computation for a letter sequence
    % Input: sequence (a string of letters, e.g., 'ACGTACGTG')
    % Output: lzc (the computed complexity value)
    
    sequence = char(sequence);  % Ensure input is a character array
    n = length(sequence);       % Length of the input sequence
    lzc = 1;                    % Initial complexity
    i = 1;                      % Index for the start of a new block
    k = 1;                      % Index for checking new substrings
    substr = sequence(1);       % Start with the first letter as the first substring
    
    % Loop through the sequence to identify distinct patterns
    while i + k <= n
        % Form the next substring (from i to i+k)
        if contains(sequence(1:i+k-1), sequence(i:i+k)) == false
            % New substring found, increment complexity
            lzc = lzc + 1;
            % Move to the next segment starting from i+k+1
            i = i + k;
            k = 1;
        else
            % Extend the length of the current substring (k)
            k = k + 1;
        end
    end
end

