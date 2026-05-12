%% Select ASCII (text file) exported from BESS Waveform viewer
[filename, rootDir, ~] = uigetfile({'*.txt'}, ...
      'Select .txt file exported from BESS Waveform viewer', ...
      'MultiSelect', 'off'); 

%% Load ASCII (text file) exported from BESS Waveform viewer
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);
EEGdata = EEGdata(:,1:srate);

%% Select a random single channel data
channel_data = EEGdata(randi(length(chanlist),1),:);
times = 0:1/srate:length(channel_data)/srate;
times(end) = [];

%% Do FFT
FFT_value = fft(channel_data,length(channel_data));
neg_freq = linspace(-srate/length(channel_data),-srate/2,floor(length(channel_data)/2));
pos_freq = linspace(srate/2,srate/length(channel_data),floor(length(channel_data)/2));
freqs = [0,neg_freq,pos_freq];
freqs = freqs(1:length(channel_data));
% x = ifft(FFT_value,length(channel_data));
% figure;plot(times,x);
% figure;plot(freqs,abs(FFT_value));

% PLOT
freqlist = 2:35;
y = zeros(length(freqlist),length(channel_data));
for freq_no = 1:length(freqlist)
    freqindx = [freqlist(freq_no),length(FFT_value) - freqlist(freq_no) + 2];
    FFT_value_ed = complex(zeros(1,length(FFT_value)),0);
    FFT_value_ed(freqindx) = FFT_value(freqindx);
    y(freq_no,:) = ifft(FFT_value_ed,length(channel_data));
end

freqlabel = regexp(sprintf('%0.1fHz,',abs(freqs(freqlist))),',','split');
freqlabel(end) = [];
figure;
subplot(2,2,1);plot(times,channel_data);xlabel('Time (s)');ylabel('Amplitude(uV)');title('EEG waveform');
subplot(2,2,[2,4]);accs_plotEEGwaveform(real(y),srate,freqlabel);title('sinewaves used by FFT');
subplot(2,2,3);plot(freqs,abs(FFT_value),'.-');xlim([0,freqlist(end)]);xlabel('Freq (Hz)');ylabel('Power');title('FFT');


%% Do Wavelet
freqlist = 2:35; cycles = [3,20];     
[y,freqlist] = accs_wavelet(channel_data,srate,abs(freqs(freqlist)),cycles);

freqlabel = regexp(sprintf('%0.1fHz,',abs(freqs(freqlist))),',','split');
freqlabel(end) = [];
figure;
subplot(2,2,1);plot(times,channel_data);xlabel('Time (s)');ylabel('Amplitude(uV)');title('EEG waveform');
subplot(2,2,[2,4]);accs_plotEEGwaveform(real(y),srate,freqlabel);title('sinewaves used by Wavelet');
subplot(2,2,3);plot(freqlist,mean(abs(y),2),'.-');xlim([0,freqlist(end)]);xlabel('Freq (Hz)');ylabel('Power');title('Wavelet PSD');
