%% Load EEG data
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);
freqs = [1:40];

%% Remove non-EEG channels (if any)
[~,nonEEGchannels]          = accs_generateChanlocs(chanlist);
EEGdata(nonEEGchannels,:)   = [];
chanlist(nonEEGchannels)    = [];
[num_chans,num_timepts]     = size(EEGdata);

%% Extract epoch
% timepts = [1/srate:1/srate:size(EEGdata,2)/srate];
% epoch    = EEGdata;
% [num_chans,num_timepts,num_trials] = size(epoch);

%% Compute single taper power spectrum density of the data (PWELCH algorithm)
% [PSD,psd_freqs] = pwelch(epoch,[],[],[],srate);
% % figure;plot(psd_freqs,PSD,'Linewidth',2);xlabel('Frequency (Hz)','FontSize',20);ylabel('Power (dB/Hz)','FontSize',20);set(gca,'FontSize',20)
% % xlim([0 70])
% 
% freqidx = find(psd_freqs >= 10 & psd_freqs <= 18); 
% [pks,locs] = findpeaks(PSD(freqidx),'MINPEAKHEIGHT',4);
% peakfeq = psd_freqs(freqidx(locs));
% if isempty(peakfeq)
%     peakfeq = 13;
% end
% 
% 
% [ASD,asd_freqs] = accs_computeAmplitudeSpectrum(epoch,srate,1);


%% Create wavelets
timepts = [1/srate:1/srate:size(EEGdata,2)/srate];
wavelets    = accs_generateWavelets(freqs,srate,num_timepts,[3,10],0);
[num_freqs,n_wavelet] = size(wavelets);
half_of_wavelet_size = (n_wavelet-1)/2;

n_data        = num_timepts;
n_convolution = n_wavelet + n_data - 1;
%no_fft_points = pow2(nextpow2(n_convolution));
no_fft_points = n_convolution;

% Compute FFT of wavelets
wavelet_fft = fft(wavelets,no_fft_points,2)';

% Scale the wavelet amplitude to 1 in freq domain
wavelet_fft = bsxfun(@rdivide,wavelet_fft,max(wavelet_fft));

% Compute FFT of data and replicate for each wavelet
eegfft = fft(EEGdata,no_fft_points,2);
    
tfvalues = zeros(num_freqs,n_data,num_chans);
for chan_no = 1:num_chans

    % Replicate FFT of EEG channel for each wavelet
    eegfft_matrix = repmat(eegfft(chan_no,:)',[1,num_freqs]); 

    % Dot product of FFTs (NOTE: this leads to circular convolution and not linear convolution)
    eegconv = ifft(wavelet_fft.*eegfft_matrix);
    
    % Flipping the order of frequencies
    eegconv = flipud(eegconv);
    
    % Remove the extra points to get only the linear convolution values
    eegconv = eegconv(1:n_convolution,:);        

    % Remove half-wavelet timepoints on either sides to discard edge artifacts        
    temp_tfvalues = eegconv((half_of_wavelet_size):(n_convolution-half_of_wavelet_size-1),:);
    tfvalues(:,:,chan_no) = temp_tfvalues';
end

%% Plot the time frequency graph
figure;
chan_indx = find(strcmpi(chanlist,'FP1'));
plotype = 'voltage';
base_timepts = [0 1];
subplot(10,1,[1:7]);

    imagedata = (2*(abs(tfvalues(:,:,chan_indx))));
    color_unit = 'uV';
    switch plotype
        case 'power'
            imagedata = imagedata.^2;
            color_unit = 'uV^2';
        case 'dB'
            % compute dB relative to whole epoch
            base_idx = dsearchn(timepts',[base_timepts(1) base_timepts(2)]');
            baseMean = mean(imagedata(:,base_idx(1):base_idx(2)),2);
            db = 10*log(bsxfun(@rdivide,imagedata,baseMean));
            color_unit = 'dB';
    end

    imagesc(timepts,freqs,imagedata);
    set(gca,'YDir','normal');xlim([timepts(1),timepts(end)]);
    caxis([-20 20]);
    color_id = colorbar('location','northoutside');
    set(get(color_id,'ylabel'),'string',color_unit);
subplot(10,1,[9:10]);
    plot(timepts,EEGdata(chan_indx,:));
    xlim([timepts(1),timepts(end)]);
    
    
figure;
freq_indx = 13;
plot(timepts,imagedata(freq_indx,:));
figure;
freq_indx = 13;
plot(timepts,db(freq_indx,:));

power_values = abs(tfvalues')';
min_power = bsxfun(@minus, power_values, min(power_values,[],2));
normalised_power = bsxfun(@rdivide,bsxfun(@minus, power_values, min(power_values,[],2)),...
    bsxfun(@minus, max(power_values,[],2), min(power_values,[],2)));
for freq_no = 1:num_freqs
    normalised_power(freq_no,:) = smooth(normalised_power(freq_no,:),srate);
end
phase_values = angle(tfvalues')';

%% Plot the waveforms
figure;
subplot(411);plot(timepts,epoch,'k');ylim([-75,75]);
subplot(412);plot(timepts,normalised_power(1,:),'r');ylim([0,1]);
subplot(413);plot(timepts,normalised_power(2,:),'b');ylim([0,1]);
subplot(414);plot(timepts,normalised_power(3,:),'b');ylim([0,1]);