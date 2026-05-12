function [result] = accs_PAC_compute(EEGdata,srate,freq4phase,freq4power,num_iter,plot_option)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_PAC_compute
%   - To compute Phase amplitude coupling (PAC) and Modulation Index (MI) 
%     using wavelet
% 
% Usage:    [result] = accs_PAC_compute(EEGdata,srate,freq4phase,freq4power,num_iter,plot_option)
% 
% Inputs:
%   EEGdata     = data array (channel x timepoints)
%   srate       = sampling rate of EEG data 
%   freq4phase  = lower frequency, whose phase need to be computed
%   freq4power  = higher frequency, whose power envelope need to be computed
%   num_iter    = number of iterations for permutation 
%                 [if 0, then no permuation or z-score]
%   plot_option = whether to plot or not (default = 1)
% 
% Outputs:
%   results     = structure with z-scored and observed values of: 
%       PAC:  Regular phase-amplitude cross-frequency coupling (Euler's formula)
%       dPAC: De-biasing phase-amplitude cross-frequency coupling
%       PLV:  Phase locking value
%       MI:   Modulation index (Entropy based)
%       PLC:  Phase clustering vector length [only observed value]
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
%   - 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

n_electrodes = size(EEGdata,1);
n_data       = size(EEGdata,2);
eegtime      = (0:n_data-1)/srate;

if nargin < 6 
    plot_option = 1;
end

% wavelet and FFT parameters
time          = -1:1/srate:1;
half_of_wavelet_size = (length(time)-1)/2;
n_wavelet     = length(time);
n_convolution = n_wavelet + n_data-1;

% wavelet for phase and its FFT
wavelet4phase     = exp(2*1i*pi*freq4phase.*time) .* exp(-time.^2./(2*(4/(2*pi*freq4phase))^2));
fft_wavelet4phase = fft(wavelet4phase,n_convolution);

% wavelet for power and its FFT
wavelet4power     = exp(2*1i*pi*freq4power.*time) .* exp(-time.^2./(2*(4/(2*pi*freq4power))^2));
fft_wavelet4power = fft(wavelet4power,n_convolution);

% get FFT of EEG data
fft_EEGdata = fft(EEGdata,n_convolution,2);

PACz     = zeros(n_electrodes,1);
dPACz    = zeros(n_electrodes,1);
PLVz     = zeros(n_electrodes,1);
MIz      = zeros(n_electrodes,1);
obs_PAC  = zeros(n_electrodes,1);
obs_dPAC = zeros(n_electrodes,1);
obs_PLV  = zeros(n_electrodes,1);
obs_MI   = zeros(n_electrodes,1);
obs_PC   = zeros(n_electrodes,1);

for chan_no = 1:n_electrodes

    chan_eeg     = EEGdata(chan_no,:);
    fft_chan_eeg = fft_EEGdata(chan_no,:);

    % get phase values
    convolution_result_fft = ifft(fft_wavelet4phase.*fft_chan_eeg,n_convolution);
    phase = angle(convolution_result_fft(half_of_wavelet_size+1:end-half_of_wavelet_size));

    % get power values
    convolution_result_fft = ifft(fft_wavelet4power.*fft_chan_eeg,n_convolution);
    pwr = abs(convolution_result_fft(half_of_wavelet_size+1:end-half_of_wavelet_size)).^2;

    %% Calculate observed regular phase-amplitude cross-frequency coupling (Euler's formula)
    obs_PAC(chan_no) = abs(mean(pwr.*exp(1i*phase)));
    
    %% Calculate observed debiasing phase-amplitude cross-frequency coupling
    debias_term = mean(exp(1i*phase)); % phase clustering bias
    obs_dPAC(chan_no) = abs(mean((exp(1i*phase) - debias_term) .* pwr)); % substrating phase clustering bias here
    
    %% Calculate observed phase clustering vector length
    obs_PC(chan_no) = abs(mean(exp(1i*phase)));
    
    %% Calculate observed phase locking value
    obs_PLV(chan_no) = abs(mean(exp(1i*(phase- angle(hilbert(detrend(pwr)))))));

    %% Calculate observed Modulation index (Entropy based)
    n_hist_bins = 36;
    phase_edges     = linspace(min(phase),max(phase),n_hist_bins+1);
    amp_by_phases   = zeros(1,n_hist_bins);
    for i = 1:n_hist_bins
        amp_by_phases(i) = mean(pwr(phase>phase_edges(i) & phase<phase_edges(i+1)));
    end
    amp_by_phases(amp_by_phases == 0) = eps;% Make sure no zeros as log of zero is inf
    obs_amp_probability = amp_by_phases ./ sum(amp_by_phases);% convert to probability
    obs_amp_entropy = -sum((obs_amp_probability .* log2(obs_amp_probability)));% Shannon entropy
    max_entropy = log2(n_hist_bins);
    obs_MI(chan_no) = 100*(max_entropy - obs_amp_entropy)/max_entropy;% ratio


    %% Calculate surrogate PAC and MI measures using permutation
    if num_iter ~=0
        permutation_method = 4;
        permuted_PAC  = zeros(1,num_iter);
        permuted_dPAC = zeros(1,num_iter);
        permuted_PLV  = zeros(1,num_iter);
        permuted_MI   = zeros(1,num_iter);

        for i=1:num_iter
            switch permutation_method
                case 1 % Permutation method 1: select random time point
                    random_timepoint = randsample(round(length(chan_eeg)*.8),1) + round(length(chan_eeg)*.1);
                    permuted_pwr    = [pwr(random_timepoint:end),pwr(1:random_timepoint-1)];

                case 2 % Permutation method 2: totally randomize power time series
                    permuted_pwr    = pwr(randperm(length(pwr)));

                case 3 % Permutation method 3: FFT-based power time series randomization
                    f = fft(pwr); % compute FFT
                    A = abs(f);   % extract amplitudes
                    zphs = cos(angle(f))+1i*sin(angle(f)); % extract phases
                    permuted_phase = zphs(randperm(length(zphs)));
                    permuted_pwr = real(ifft(A.*permuted_phase)); % recombine using randomized phases (note: use original phases to prove that this method reconstructs the original signal)
                    permuted_pwr = permuted_pwr - min(permuted_pwr);

                case 4 % Permutation method 4: FFT-based power time series randomization - with inversion & smoothing
                    f = fft(pwr); % compute FFT
                    A = abs(f);   % extract amplitudes
                    zphs = cos(angle(f))+1i*sin(angle(f)); % extract phases
                    permuted_phase = zphs(randperm(length(zphs)));
                    permuted_pwr = real(ifft(A.*permuted_phase)); % recombine using randomized phases (note: use original phases to prove that this method reconstructs the original signal)
                    permuted_pwr = smooth(-permuted_pwr,srate/freq4power)';
                    permuted_pwr = permuted_pwr - min(permuted_pwr);

            end


            % Calculate permuted regular phase-amplitude cross-frequency coupling (Euler's formula)
            permuted_PAC(i) = abs(mean(permuted_pwr.*exp(1i*phase)));

            % Calculate permuted debiasing phase-amplitude cross-frequency coupling
            debias_term = mean(exp(1i*phase)); % phase clustering bias
            permuted_dPAC(i) = abs(mean((exp(1i*phase) - debias_term) .* permuted_pwr)); % substrating phase clustering bias here

            % Calculate permuted phase locking value
            permuted_PLV(i) = abs(mean(exp(1i*(phase- angle(hilbert(detrend(permuted_pwr)))))));

            amp_by_phases   = zeros(1,n_hist_bins);
            for bin_no = 1:n_hist_bins
                amp_by_phases(bin_no) = mean(permuted_pwr(phase>phase_edges(bin_no) & phase<phase_edges(bin_no+1)));
            end
            amp_by_phases(amp_by_phases == 0) = eps;% Make sure no zeros as log of zero is inf
            permuted_amp_probability = amp_by_phases ./ sum(amp_by_phases);% convert to probability
            permuted_amp_entropy = -sum((permuted_amp_probability .* log2(permuted_amp_probability)));
            max_entropy = log2(n_hist_bins);
            permuted_MI(i) = 100*(max_entropy - permuted_amp_entropy)/max_entropy;

        end

        %% Compute z-scored PAC & MI
        %permuted_PAC_CI = prctile(permuted_PAC,[100*0.05/2,100*(1-0.05/2)],2);
        %PACz(chan_no)  = obs_PAC(chan_no)/permuted_PAC_CI(2);
        PACz(chan_no) = (obs_PAC(chan_no) - mean(permuted_PAC))/std(permuted_PAC);

        %permuted_dPAC_CI = prctile(permuted_dPAC,[100*0.05/2,100*(1-0.05/2)],2);
        %dPACz(chan_no)  = obs_dPAC(chan_no)/permuted_dPAC_CI(2);
        dPACz(chan_no) = (obs_dPAC(chan_no) - mean(permuted_dPAC))/std(permuted_dPAC);

        %permuted_PLV_CI = prctile(permuted_PLV,[100*0.05/2,100*(1-0.05/2)],2);
        %PLVz(chan_no)  = obs_PLV(chan_no)/permuted_PLV_CI(2);
        PLVz(chan_no) = (obs_PLV(chan_no) - mean(permuted_PLV))/std(permuted_PLV);

        %PACz(chan_no) = (obs_PAC(chan_no) - mean(permuted_PAC))/std(permuted_PAC);

        permuted_MI_CI = prctile(permuted_MI,[100*0.05/2,100*(1-0.05/2)],2);
        MIz(chan_no)  = (obs_MI(chan_no)/permuted_MI_CI(2));
    else
        PACz    = [];
        dPACz   = [];
        PLVz    = [];
        MIz     = [];
    end
end

%% Collate the values into result structure
result.obs_PAC      = obs_PAC;
result.PACz         = PACz;
result.obs_dPAC     = obs_dPAC;
result.dPACz        = dPACz;
result.obs_PLV      = obs_PLV;
result.PLVz         = PLVz;
result.obs_MI       = obs_MI;
result.MIz          = MIz;
result.obs_PC       = obs_PC;

if plot_option == 1

    % %% Plot
    figure(gcf);

    %%%%%% Observed %%%%%%
    % plot power and phase
    subplot(231)
    plot(eegtime,phase)
    hold on
    plot(eegtime,(pwr-mean(pwr))/std(pwr),'r')
    legend({sprintf('%2.1f Hz phase',freq4phase);sprintf('%2.1f Hz power',freq4power)},'Location','NorthEast')
    set(gca,'xlim',[0,eegtime(min([2*srate,size(eegtime,2)]))],'ylim',[-5,5]);
    axis square
    title('Observed');

    % plot power as a function of phase in polar space
    subplot(232)
    %polar(phase,pwr,'.')
    [X,Y] = pol2cart(phase_edges(1:end-1),obs_amp_probability);
    compass(X,Y)

    % plot histogram of power over phase
    subplot(233)
    bar(phase_edges(1:end-1),obs_amp_probability,'histc');
    set(gca,'xlim',[phase_edges(1) phase_edges(end)])
    xlabel([ 'Phase at ' num2str(freq4phase) ' Hz (rad.)' ])
    ylabel([ 'Power at ' num2str(freq4power) ' Hz' ])
    set(gca,'xlim',[-3.5 3.5],'xtick',-pi:pi/2:pi)
    title(sprintf('MI = %2.3f; PAC = %2.1f',obs_MI(end),obs_PAC(end)));
    axis square

    %%%%%% Permuted %%%%%%
    subplot(245)
    hist(permuted_PAC,num_iter/4);hold on;
    plot(obs_PAC(end),0,'or');hold off;
    title(sprintf('PAC = %2.3f; PACz = %2.3f',obs_PAC(end),PACz(end)));
    
    subplot(246)
    hist(permuted_dPAC,num_iter/4);hold on;
    plot(obs_dPAC(end),0,'or');hold off;
    title(sprintf('dPAC = %2.3f; dPACz = %2.3f',obs_dPAC(end),dPACz(end)));
    
    subplot(247)
    hist(permuted_PLV,num_iter/4);hold on;
    plot(obs_PLV(end),0,'or');hold off;
    title(sprintf('PLV = %2.3f; PLVz = %2.3f',obs_PLV(end),PLVz(end)));
    
    subplot(248)
    hist(log10(permuted_MI),num_iter/4);hold on;
    plot(log10(obs_MI(end)),0,'or');hold off;
    title(sprintf('MI = %2.3f; MIz = %2.3f',obs_MI(end),MIz(end)));
    
%     % plot power and phase
%     subplot(234)
%     plot(eegtime,phase)
%     hold on
%     plot(eegtime,(permuted_pwr-mean(permuted_pwr))/std(permuted_pwr),'r')
%     legend({sprintf('%2.1f Hz phase',freq4phase);sprintf('%2.1f Hz power',freq4power)},'Location','NorthEast')
%     set(gca,'xlim',[0,eegtime(min([2*srate,size(eegtime,2)]))],'ylim',[-5,5]);
%     axis square
%     title('Permuted');
% 
%     % plot power as a function of phase in polar space
%     subplot(235)
%     %polar(phase,permuted_pwr,'.')
%     [X,Y] = pol2cart(phase_edges(1:end-1),permuted_amp_probability);
%     compass(X,Y)
% 
%     % plot histogram of power over phase
%     subplot(236)
%     bar(phase_edges(1:end-1),permuted_amp_probability,'histc');
%     set(gca,'xlim',[phase_edges(1) phase_edges(end)])
%     xlabel([ 'Phase at ' num2str(freq4phase) ' Hz (rad.)' ])
%     ylabel([ 'Power at ' num2str(freq4power) ' Hz' ])
%     set(gca,'xlim',[-3.5 3.5],'xtick',-pi:pi/2:pi)
%     title(sprintf('MI = %2.3f; PAC = %2.1f',permuted_MI(end),permuted_PAC(end)));
%     axis square
    
end



% % compute PACz and plot
% figure
% for i=1:3
%     subplot(2,3,i)
%     
%     % plot example power time series
%     switch i
%         case 1
%             plot(eegtime,permuted_pwr)
%             title('H_0: Time-shifted')
%         case 2
%             plot(eegtime,pwr(randperm(length(pwr))))
%             title('H_0: randomized')
%         case 3
%             plot(eegtime,permuted_pwr)
%             title('H_0: FFT-derived randomization')
%     end
%     set(gca,'xlim',[0 eegtime(end)],'ylim',[min(pwr) max(pwr)])
%     
%     % plot null-hypothesis distribution
%     subplot(2,3,i+3)
%     PACz = (obs_PAC-mean(permuted_PAC(i,:)))/std(permuted_PAC(i,:));
%     [y,x]=hist(permuted_PAC(i,:),50);
%     h=bar(x,y,'histc');
%     set(h,'linestyle','none');
%     hold on
%     plot([obs_PAC obs_PAC],get(gca,'ylim')/2,'m','linew',3)
%     legend({'Permuted values';'Observed value'})
%     xlabel('Modulation strength'), ylabel('Number of observations')
%     title([ 'PAC_z = ' num2str(PACz) ])
% end