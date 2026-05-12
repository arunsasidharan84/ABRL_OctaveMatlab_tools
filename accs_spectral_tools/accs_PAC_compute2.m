function [result] = accs_PAC_compute2(tfvalues,freqs,srate,freq4phase,freq4power,num_iter,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_PAC_compute2
%   - To compute Phase amplitude coupling (PAC) and Modulation Index (MI) 
%     from wavelet data
% 
% Usage:    [result] = accs_PAC_compute2(tfvalues,freqs,srate,freq4phase,freq4power,num_iter)
% 
% Inputs:
%   tfvalues    = Complex time-frequency values
%                 [nfreq x nsamples x nchan]
%   freqs       = frequencies contained in tfvalues
%   srate       = sampling rate of EEG data 
%   freq4phase  = lower frequency, whose phase need to be computed
%   freq4power  = higher frequency, whose power envelope need to be computed
%   num_iter    = number of iterations for permutation 
%                 [if 0, then no permuation or z-score]
% 
% Optional Inputs:
%   permutation_method =    1 - select random time point
%                           2 - totally randomize power time series
%                           3 - FFT-based power time series randomization
%                           4 - FFT-based power time series randomization + smoothing and inversion of power values                           
% 
% Outputs:
%   results     = structure with z-scored and observed values of: 
%       PAC:  Regular phase-amplitude cross-frequency coupling (Euler's formula)
%       dPAC: De-biasing phase-amplitude cross-frequency coupling
%       PLV:  Phase locking value
%       MI:   Modulation index (Entropy based)
%       PLC:  Phase clustering vector length [only observed value]
%     [Also, the input parameters line srate, freqs, tfvalues, etc.]     
% 
% Disclaimer:
%   This code is originally from mikexcohen@gmail.com and optimised to add
%   MI
% 
%   PAC index is based on: [Canolty et al., 2006] & [Cohen, 2014 - Chapter 30]
%   Modulation index (MI) is based on: [Tort et al., 2010]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 2014 Mike X Cohen (mikexcohen@gmail.com)
% Modified author: Jan 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 2014 Mike X Cohen (mikexcohen@gmail.com)
% Copyright (C) 2019 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Modified on 09-MAR-2019 by Dr Arun Sasidharan;
%   - Bug fixes
% Modified on 31-AUG-2019 by Dr Arun Sasidharan;
%   - Now takes pre-computed time frequency data
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin >=3
    permutation_method = varargin{1};
else
    permutation_method = 4;
end

[~,n_data,n_electrodes] = size(tfvalues);

% Get frequency indices
[~,freq4phase_indx] = arrayfun(@(x) min(abs(freqs-x)),freq4phase);
[~,freq4power_indx] = arrayfun(@(x) min(abs(freqs-x)),freq4power);
freq4phase = freqs(unique(freq4phase_indx));
freq4power = freqs(unique(freq4power_indx));

if isempty(freq4phase_indx) || isempty(freq4power_indx)
    error('Data for requested frequencies not provided')
end

n_hist_bins = 36;

% Initialize variables
PACz     = zeros(length(freq4phase),length(freq4power),n_electrodes);
dPACz    = zeros(length(freq4phase),length(freq4power),n_electrodes);
PLVz     = zeros(length(freq4phase),length(freq4power),n_electrodes);
MIz      = zeros(length(freq4phase),length(freq4power),n_electrodes);
obs_PAC  = zeros(length(freq4phase),length(freq4power),n_electrodes);
obs_dPAC = zeros(length(freq4phase),length(freq4power),n_electrodes);
obs_PLV  = zeros(length(freq4phase),length(freq4power),n_electrodes);
obs_MI   = zeros(length(freq4phase),length(freq4power),n_electrodes);
obs_PC   = zeros(length(freq4phase),length(freq4power),n_electrodes);
permuted_PAC  = zeros(num_iter,n_electrodes,length(freq4phase),length(freq4power));
permuted_dPAC = zeros(num_iter,n_electrodes,length(freq4phase),length(freq4power));
permuted_PLV  = zeros(num_iter,n_electrodes,length(freq4phase),length(freq4power));
permuted_MI   = zeros(num_iter,n_electrodes,length(freq4phase),length(freq4power));

obs_amp_probability = zeros(n_hist_bins,n_electrodes,length(freq4phase),length(freq4power));
phase_edges         = zeros(length(freq4phase),n_hist_bins+1);


for chan_no = 1:n_electrodes        
    for phase_no = 1:length(freq4phase)
        phase = squeeze(angle(tfvalues(freq4phase_indx(phase_no),:,:)));% Get phase values  
        if size(phase,1) == 1
            phase = phase'; % For single channel data Dimension order may change after "squeeze" function 
        end
        for power_no = 1:length(freq4power)                        
            pwr = squeeze(abs(tfvalues(freq4power_indx(power_no),:,:)).^2);% Get power values
            if size(pwr,1) == 1
                pwr = pwr'; % For single channel data Dimension order may change after "squeeze" function 
            end
            pwr_temp = pwr; pwr_temp(isnan(pwr_temp)) = eps;
            
            %% Calculate observed regular phase-amplitude cross-frequency coupling (Euler's formula)
            obs_PAC(phase_no,power_no,:) = abs(nanmean(pwr.*exp(1i*phase)));

            %% Calculate observed debiasing phase-amplitude cross-frequency coupling
            debias_term = nanmean(exp(1i*phase)); % phase clustering bias
            obs_dPAC(phase_no,power_no,:) = abs(nanmean((exp(1i*phase) - debias_term) .* pwr)); % substrating phase clustering bias here

            %% Calculate observed phase clustering vector length
            obs_PC(phase_no,power_no,:) = abs(nanmean(exp(1i*phase)));

            %% Calculate observed phase locking value
            obs_PLV(phase_no,power_no,:) = abs(nanmean(exp(1i*(phase- angle(hilbert(detrend(pwr_temp)))))));

            %% Calculate observed Modulation index (Entropy based)            
            phase_edges(phase_no,:) = linspace(min(min(phase)),max(max(phase)),n_hist_bins+1);
            amp_by_phases   = zeros(n_hist_bins,n_electrodes);
            for bin_no = 1:n_hist_bins
                amp_by_phases(bin_no,:) = nanmean(pwr.*(phase>phase_edges(phase_no,bin_no) & phase<phase_edges(phase_no,bin_no+1)));
            end
            amp_by_phases(amp_by_phases == 0) = eps;% Make sure no zeros as log of zero is inf
            obs_amp_probability(:,:,phase_no,power_no) = amp_by_phases ./ sum(amp_by_phases);% convert to probability
            obs_amp_entropy = -sum((obs_amp_probability(:,:,phase_no,power_no) ...
                .* log2(obs_amp_probability(:,:,phase_no,power_no))));% Shannon entropy
            max_entropy = log2(n_hist_bins);
            obs_MI(phase_no,power_no,:) = 100*(max_entropy - obs_amp_entropy)/max_entropy;% ratio


            %% Calculate surrogate PAC and MI measures using permutation
            if num_iter ~=0       
                for i=1:num_iter
                    switch permutation_method
                        case 1 % Permutation method 1: select random time point
                            random_timepoint = randsample(round(n_data*.8),1) + round(n_data*.1);
                            permuted_pwr    = [pwr(random_timepoint:end,:);pwr(1:random_timepoint-1,:)];

                        case 2 % Permutation method 2: totally randomize power time series
                            permuted_pwr    = pwr(randperm(n_data),:);

                        case 3 % Permutation method 3: FFT-based power time series randomization
                            if i== 1
                                
                                f = fft(pwr_temp); % compute FFT
                                A = abs(f);   % extract amplitudes
                                zphs = cos(angle(f))+1i*sin(angle(f)); % extract phases
                            end
                            permuted_phase = zphs(randperm(n_data),:);
                            permuted_pwr = real(ifft(A.*permuted_phase)); % recombine using randomized phases (note: use original phases to prove that this method reconstructs the original signal)
                            permuted_pwr = permuted_pwr - min(permuted_pwr);

                        case 4 % Permutation method 4: FFT-based power time series randomization - with inversion & smoothing
                            if i== 1
                                
                                f = fft(pwr_temp); % compute FFT
                                A = abs(f);   % extract amplitudes
                                zphs = cos(angle(f))+1i*sin(angle(f)); % extract phases
                            end
                            permuted_phase = zphs(randperm(length(zphs)),:);
                            permuted_pwr = -real(ifft(A.*permuted_phase)); % recombine using randomized phases and invert
                            try % Smooth the values
                                smoothspan = (round((srate/freq4power(power_no))/2)*2)-1; % Make sure this is odd value 
                                permuted_pwr = smoothdata(permuted_pwr,'movmean',smoothspan);
                            catch
                            end
                            permuted_pwr = permuted_pwr - min(permuted_pwr);

                    end


                    % Calculate permuted regular phase-amplitude cross-frequency coupling (Euler's formula)
                    permuted_PAC(i,:,phase_no,power_no) = abs(mean(permuted_pwr.*exp(1i*phase)));

                    % Calculate permuted debiasing phase-amplitude cross-frequency coupling
                    debias_term = mean(exp(1i*phase)); % phase clustering bias
                    permuted_dPAC(i,:,phase_no,power_no) = abs(mean((exp(1i*phase) - debias_term) .* permuted_pwr)); % substrating phase clustering bias here

                    % Calculate permuted phase locking value
                    permuted_PLV(i,:,phase_no,power_no) = abs(mean(exp(1i*(phase- angle(hilbert(detrend(permuted_pwr)))))));

                    amp_by_phases   = zeros(n_hist_bins,n_electrodes);
                    for bin_no = 1:n_hist_bins
                        amp_by_phases(bin_no,:) = mean(permuted_pwr.*(phase>phase_edges(phase_no,bin_no) & phase<phase_edges(phase_no,bin_no+1)));
                    end
                    amp_by_phases(amp_by_phases == 0) = eps;% Make sure no zeros as log of zero is inf
                    permuted_amp_probability = amp_by_phases ./ sum(amp_by_phases);% convert to probability
                    permuted_amp_entropy = -sum((permuted_amp_probability .* log2(permuted_amp_probability)));
                    max_entropy = log2(n_hist_bins);
                    permuted_MI(i,:,phase_no,power_no) = 100*(max_entropy - permuted_amp_entropy)/max_entropy;

                end

                %% Compute z-scored values
                PACz(phase_no,power_no,:) = (squeeze(obs_PAC(phase_no,power_no,:))' - mean(permuted_PAC(:,:,phase_no,power_no)))./std(permuted_PAC(:,:,phase_no,power_no));

                dPACz(phase_no,power_no,:) = (squeeze(obs_dPAC(phase_no,power_no,:))' - mean(permuted_dPAC(:,:,phase_no,power_no)))./std(permuted_dPAC(:,:,phase_no,power_no));

                PLVz(phase_no,power_no,:) = (squeeze(obs_PLV(phase_no,power_no,:))' - mean(permuted_PLV(:,:,phase_no,power_no)))./std(permuted_PLV(:,:,phase_no,power_no));

                permuted_MI_CI = prctile(permuted_MI(:,:,phase_no,power_no),[100*0.05/2,100*(1-0.05/2)],1);
                MIz(phase_no,power_no,:)  = (squeeze(obs_MI(phase_no,power_no,:))'./permuted_MI_CI(2,:));
            else
                PACz    = [];
                dPACz   = [];
                PLVz    = [];
                MIz     = [];
            end
        end
    end
end

%% Collate the values into result structure
result.obs_PAC          = obs_PAC;
result.PACz             = PACz;
result.permuted_PAC     = permuted_PAC;
result.obs_dPAC         = obs_dPAC;
result.dPACz            = dPACz;
result.permuted_dPAC    = permuted_dPAC;
result.obs_PLV          = obs_PLV;
result.PLVz             = PLVz;
result.permuted_PLV     = permuted_PLV;
result.obs_MI           = obs_MI;
result.MIz              = MIz;
result.permuted_MI      = permuted_MI;
result.obs_PC           = obs_PC;

result.freqs        = freqs;
result.srate        = srate;
result.tfvalues     = tfvalues;
result.freq4phase   = freq4phase;
result.freq4power   = freq4power;
result.num_iter     = num_iter;
result.obs_amp_probability = obs_amp_probability;
result.phase_edges  = phase_edges;
