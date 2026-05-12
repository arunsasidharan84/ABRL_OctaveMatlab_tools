function [results_pte] = accs_computePTEconnectivity(eeg_data, srate, freq_bands,delay,binsize)
% Computes Phase Transfer Entropy for multiple frequency bands and epochs.
%
%   [results_pte] = accs_computePTEconnectivity(eeg_data, srate, freq_bands)
%
%   Inputs:
%       eeg_data    : A matrix of EEG data [channels x time x epochs].
%       srate       : The sampling rate of the data in Hz.
%       freq_bands  : A matrix where each row is a frequency band [low_freq, high_freq].
%
%   Output:
%       results_pte : A structure array containing PTE results for each band.
%                     Each element has fields:
%                       .band   : The frequency band [low_freq, high_freq].
%                       .PTE    : The raw PTE matrix.
%                       .dPTE   : The normalized PTE matrix.
% 
% Phase Transfer Entropy as described in:
% M Lobier, F Siebenhuhner, S Palva, JM Palva (2014) Phase transfer entropy: a novel phase-based measure for directed connectivity in networks coupled by oscillatory interactions. Neuroimage 85, 853-872
% with implemementation inspired by Java code by C.J. Stam (https://home.kpn.nl/stam7883/brainwave.html)
% Note that implementations differ in normalisation, as well as choices for binning and delay
%
% Authors: Matteo Fraschini, Arjan Hillebrand in Brainstorm's
% "PhaseTE_MF.m"

if nargin < 4
    delay = [];
elseif isdeployed
    delay = num2str(delay);% convert string to number for compiled files
end

if nargin < 5
    binsize = 'scott'; % default
end
if isdeployed && ~strcmp(binsize, 'scott') && ~strcmp(binsize, 'otnes')
    binsize = str2double(binsize); % convert string to number for compiled files
end

[num_channels, num_time_points, num_epochs] = size(eeg_data);
num_bands = size(freq_bands, 1);

% Initialize storage for all results
all_PTE  = zeros(num_channels, num_channels, num_epochs, num_bands);
all_dPTE = zeros(num_channels, num_channels, num_epochs, num_bands);

fprintf('Starting epoch-wise multi-band PTE computation for %d channels, %d epochs, and %d bands...\n', num_channels, num_epochs, num_bands);

% Reshape 3D data to 2D for efficient filtering
reshaped_data_for_filter = reshape(eeg_data, num_channels, num_time_points * num_epochs);

for k = 1:num_bands
    current_band = freq_bands(k, :);
    low_freq = current_band(1);
    high_freq = current_band(2);
    
    fprintf('  -> Processing band: %d - %d Hz\n', low_freq, high_freq);
    
    % Filter the 2D reshaped data
    filtered_reshaped_data = eegfilt(reshaped_data_for_filter, srate, low_freq, high_freq);
    
    % Reshape the filtered data back to 3D for epoch-wise processing
    filtered_data_all_epochs = reshape(filtered_reshaped_data, num_channels, num_time_points, num_epochs);

    for epoch_no = 1:num_epochs
        try
            fprintf('    - Analyzing epoch %d of %d\n', epoch_no, num_epochs);
    
            % Extract one epoch at a time for calculation
            data_for_pte = filtered_data_all_epochs(:, :, epoch_no)'; % Transpose for PTE function
    
            % Call the vectorized PTE calculation on this single epoch
            [dPTE_epoch, PTE_epoch] = PhaseTE_MF_Nested(data_for_pte,delay,binsize);
            
            % Store the results
            all_PTE(:,:,epoch_no,k)  = PTE_epoch;
            all_dPTE(:,:,epoch_no,k) = dPTE_epoch;
        catch error
            fprintf('    - SKIPPED epoch %d of %d\n', epoch_no, num_epochs);
            continue
        end
    end
end

% Average the results across all epochs
results_pte = struct('band', cell(num_bands, 1), 'PTE', [], 'dPTE', []);
for k = 1:num_bands
    results_pte(k).band = freq_bands(k, :);
    results_pte(k).PTE  = trimmean(all_PTE(:,:,:,k), 20,3);
    results_pte(k).dPTE = trimmean(all_dPTE(:,:,:,k), 20,3);
end

fprintf('Multi-band PTE computation completed successfully.\n');

    function [dPTE, PTE] = PhaseTE_MF_Nested(data,delay,binsize)
        
        L = size(data, 1); % number of samples
        N = size(data, 2); % number of signals
        PTE = zeros(N, N);
        dPTE = zeros(N, N);
        
        complex_data = hilbert(data);
        phase_data = angle(complex_data);
        phase_data = phase_data + pi;
        
        % delay = [];
        if isempty(delay)
            counter1 = 0; counter2 = 0;
            for j=1:N
                for i=2:L-1
                    counter1 = counter1 + 1;
                    if (phase_data(i-1,j)-pi)*(phase_data(i+1,j)-pi)<0
                        counter2 = counter2 + 1;
                    end
                end
            end
            delay = round(counter1/counter2);
        end
        
        % binsize = 'scott';
        if strcmp(binsize, 'scott')
            binsize_val = 3.49 * mean(std(phase_data)) * L^(-1/3);
        else
            Nbins = exp(0.626 + 0.4 * log(L-delay-1));
            binsize_val = 2 * pi / Nbins;
        end
        Nbins = ceil(2 * pi / binsize_val);
        
        my_nansum = @(A) nansum(A, 'all');

        for i = 1:N
            for j = 1:N
                if i ~= j
                    rn_ypr = ceil((phase_data(1+delay:end, j) / binsize_val));
                    rn_y = ceil((phase_data(1:end-delay, j) / binsize_val));
                    rn_x = ceil((phase_data(1:end-delay, i) / binsize_val));
                    
                    rn_ypr(rn_ypr > Nbins) = Nbins;
                    rn_y(rn_y > Nbins) = Nbins;
                    rn_x(rn_x > Nbins) = Nbins;
                    
                    N_obs = L - delay;
                    
                    Py = accumarray(rn_y, 1, [Nbins, 1]) / N_obs;
                    
                    linear_idx_2d_1 = sub2ind([Nbins, Nbins], rn_ypr, rn_y);
                    Pypr_y = reshape(accumarray(linear_idx_2d_1, 1, [Nbins^2, 1]), Nbins, Nbins) / N_obs;
                    
                    linear_idx_2d_2 = sub2ind([Nbins, Nbins], rn_y, rn_x);
                    Py_x = reshape(accumarray(linear_idx_2d_2, 1, [Nbins^2, 1]), Nbins, Nbins) / N_obs;
                    
                    linear_idx_3d = sub2ind([Nbins, Nbins, Nbins], rn_ypr, rn_y, rn_x);
                    Pypr_y_x = reshape(accumarray(linear_idx_3d, 1, [Nbins^3, 1]), Nbins, Nbins, Nbins) / N_obs;

                    Hy = -my_nansum(Py .* log2(Py));
                    Hypr_y = -my_nansum(Pypr_y .* log2(Pypr_y));
                    Hy_x = -my_nansum(Py_x .* log2(Py_x));
                    Hypr_y_x = -my_nansum(Pypr_y_x .* log2(Pypr_y_x));
                    
                    PTE(i, j) = Hypr_y + Hy_x - Hy - Hypr_y_x;
                end
            end
        end
        
        tmp = triu(PTE) + tril(PTE)';
        dPTE = triu(PTE./tmp, 1) + tril(PTE./tmp', -1);
    end
end