%% Select EEG file of the subject
[filename, inputDir, ~] = uigetfile(...
    {'*.edf','EDF file';'*.vhdr','BrainVision file';'*.set','EEGLAB file'}, ...
    'Select EEG file', ...
    'MultiSelect', 'off');  

%% Load EEGLAB functions for filter, load brainvisiob file & ASR
eeglab('nogui')
eeglabpath              = which('eeglab'); 
eeglabpath              = fileparts(eeglabpath);
try
    eeglabfilterfoldername  = subdir(fullfile(eeglabpath, 'eegfilt.m'));
    eeglabfilterfoldername  = eeglabfilterfoldername.folder;
    addpath(eeglabfilterfoldername);
    
    eeglabloadbvfoldername  = subdir(fullfile(eeglabpath, 'pop_loadbv.m'));
    eeglabloadbvfoldername  = eeglabloadbvfoldername.folder;
    addpath(eeglabloadbvfoldername);
    
    asrpath  = subdir(fullfile(eeglabpath, 'clean_artifacts.m'));
    asrpath  = asrpath.folder;
    addpath(genpath(asrpath));    
catch
end


%% Open the EEG file
cd(inputDir);
[~,~,filetype] = fileparts(filename);
switch filetype
    case '.vhdr'
        EEG = pop_loadbv(inputDir,filename,[],[]);
    case '.edf'
        EEG = accs_loadEDFtoEEG(filename);
    case '.set'
        EEG = pop_loadset(inputDir,filename);
end

   
%% Get EEG parameters
srate           = EEG.srate;
org_chanlist    = {EEG.chanlocs.labels}';   
[chanlist,chanmask] = setdiff(org_chanlist,{'ECG1','ECG2'},'stable'); 
nchans          = length(chanlist);

chanindx = find(strcmpi(org_chanlist,'Fz'));
EEGdata = double(EEG.data(chanindx,:));

% Compute the multitaper spectrogram
frequency_range = [2,40];
taper_params    = [5,9];
window_params   = [5,1];
min_NFFT        = 0; 
detrend_opt     = 'linear';   
plot_on         = 'False'; 
amplitude_range = [-0.5,35];
[spect,stimes,sfreqs] = multitaper_spectrogram(EEGdata,srate,frequency_range, taper_params, window_params, min_NFFT, detrend_opt, plot_on);

fig_id = figure;
set(fig_id, 'units','normalized','outerposition',[0 0.5 1 0.5]); 

subplot(2,1,1)
imagesc(stimes, sfreqs, spect');
axis xy
xlabel('Time (s)');
ylabel('Frequency (Hz)');
c = colorbar;
ylabel(c,'Power (dB)');
caxis(amplitude_range);
axis tight


for i = 290:length(stimes)
    
    subplot(2,1,1)
    hold on
    try
        delete(cursor_ID)
    catch
    end
    cursor_ID = plot([stimes(i),stimes(i)],[frequency_range(1),frequency_range(2)],'-.r');
    hold off
    
    subplot(2,2,3)
    plot(sfreqs,spect(i,:));
    ylim(amplitude_range);
    xlim(frequency_range);
    xlabel('Frequency (Hz)');
    ylabel('Power (dB)');
    title(sprintf('%2.1fsecs',stimes(i)));
    pause(0.2)
end