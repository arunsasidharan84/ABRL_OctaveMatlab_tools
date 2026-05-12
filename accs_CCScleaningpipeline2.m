function [EEG,preprocess_log,pipelineoptns] = accs_CCScleaningpipeline2(EEG,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_CCScleaningpipeline2
%   - Clean EEG data using the preprocessing pipeline followed at CCS
%   - Can work for continuous as well as epoched data
%   - Includes optional GPU optimisations
% 
% Usage: [cleanEEG,log,optns] = accs_CCScleaningpipeline2(EEG)
% 
% Inputs:
%       EEG             = EEGLAB structure with original EEG data
% 
% Optional Inputs:
%       pipelineoptns   = structure with cleaning pipeline options
%           steps = {...
%               'downsample',...
%               'filter',...
%               'badchannel',...
%               'ica1_blink_ecg',...
%               'ica2_other',...
%               'interpolate',...
%               'save',...
%               'epoch_badchannel',...
%               'epoch_asr',...
%               'save',...
%               'plotsnapshots'...
%                   };
%           newsrate            = 250;
%           filterbandpass      = [0.5,40];
%			filternotch         = {[47,53]};
%           FlatlineCriterion   = 5;
%           ChannelCriterion    = 0.8;
%           LineNoiseCriterion  = 4;
%           badchanmethod       = 1; % 1:'cleanraw' OR 2:'stats'
%           ica1_eyechan        = 'Fp1';
%           ica1_nepochs        = 20;
%           ica1_nsteps         = 50;
%           ica1_threshold      = [0.99,0.60];
%           ica1_removeecg      = 1;
%           ica1_removecomp     = 1;
%           ica2_BurstCriterion = 15;
%           ica2_extended       = 0; 
%           ica2_threshold      = [0.99,0.60];
%           ica2_artefacts      = {'Muscle','Line Noise','Channel Noise'};
%           ica2_removecomp     = 1; 
%           ica2_maxcomp2rem    = 0.1; 
%           ica2_maxsig2rem     = 0.3;
% 			asr_BurstCriterion  = 15; 
%           asr_epoch_threshold = 10;
%           asr_epoch_window    = 50;
%           plot_windowsize     = 30;
%           plot_nsnapshots     = 2;
%           plot_epochlen       = 2; 
%           plot_scale          = 75; 
%           plot_show           = 'off'; 
%           path_plots          = pwd; 
%           path_log            = pwd;
%           path_cleanfiles     = pwd;
%           
% 
% Outputs:
%       EEG             = EEGLAB structure with cleaned EEG data
%       preprocess_log  = structure with details of preprocessing
%       pipelineoptns   = structure with cleaning pipeline options used 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Dec 2024; Arun Sasidharan, CCS, NIMHANS
% Copyright (C) 2024 CCS, NIMHANS, Bengaluru, India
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

% --- Apply Graphics Library Setting for Stability ---
try
    opengl('save','software');
catch error
end

% Initiate log file and set default options
logfilename = 'PreprocessingLog.csv';
preprocess_log = table();
preprocess_log.time = datetime("now");
if isfield(EEG, 'setname') && ~isempty(EEG.setname)
    preprocess_log.filename = {EEG.setname};
else
    [~, fname, ~] = fileparts(EEG.filename);
    preprocess_log.filename = {fname};
end

% Define default parameters:
defpipelineoptns.steps = {...
  'downsample',...
  'filter',...
  'plotsnapshots',...
  'badchannel',...
  'ica1_blink_ecg',...
  'ica2_other',...
  'interpolate',...
  'save',...
  'epoch_badchannel',...
  'epoch_asr',...
  'save',...
  'plotsnapshots'...
      };
defpipelineoptns.newsrate            = 250;
defpipelineoptns.filterbandpass      = [0.5,40];
defpipelineoptns.filternotch         = {[47,53]};
defpipelineoptns.FlatlineCriterion   = 5;
defpipelineoptns.ChannelCriterion    = 0.8;
defpipelineoptns.LineNoiseCriterion  = 4;
defpipelineoptns.badchanmethod       = 1; % 1:'cleanraw' OR 2:'stats' 
defpipelineoptns.ica1_eyechan        = 'Fp1';
defpipelineoptns.ica1_nepochs        = 20;
defpipelineoptns.ica1_nsteps         = 50;
defpipelineoptns.ica1_threshold      = [0.99,0.60];
defpipelineoptns.ica1_removeecg      = 1;
defpipelineoptns.ica1_removecomp     = 1;
defpipelineoptns.ica2_BurstCriterion = 15;
defpipelineoptns.ica2_extended       = 0; 
defpipelineoptns.ica2_sphering       = 'off'; 
defpipelineoptns.ica2_threshold      = [0.99,0.60];
defpipelineoptns.ica2_artefacts      = {'Muscle','Line Noise','Channel Noise'};
defpipelineoptns.ica2_removecomp     = 1; 
defpipelineoptns.ica2_maxcomp2rem    = 0.1; % Proportion of total number of components/channels
defpipelineoptns.ica2_maxsig2rem     = 0.3; % Proportion of brain signal that can be removed (ICALABEL)
defpipelineoptns.asr_BurstCriterion  = 15;  % SD for continuous-level ASR
defpipelineoptns.asr_epoch_threshold = 10;  % SD for epoch-level ASR
defpipelineoptns.asr_epoch_window    = 50;
defpipelineoptns.plot_windowsize     = 30; 
defpipelineoptns.plot_nsnapshots     = 2;
defpipelineoptns.plot_epochlen       = 2; 
defpipelineoptns.plot_scale          = 75; 
defpipelineoptns.plot_show           = 'off'; 
defpipelineoptns.path_plots          = pwd; 
defpipelineoptns.path_log            = pwd; 
defpipelineoptns.path_cleanfiles     = pwd;

% --- Optimization: GPU/Parallel options ---
defpipelineoptns.use_gpu = false;
defpipelineoptns.use_parfor = false;

% Update pipelineoptns based on user input
if nargin > 1 && isstruct(varargin{1})
    pipelineoptns = varargin{1};
    paramlabels = fieldnames(defpipelineoptns);
    for no = 1:length(paramlabels)        
        if ~any(ismember(fieldnames(pipelineoptns),paramlabels{no}))
            pipelineoptns.(paramlabels{no}) = defpipelineoptns.(paramlabels{no});
        end
    end
else
    pipelineoptns = defpipelineoptns;
end

% Use GPU if requested and available
if pipelineoptns.use_gpu && gpuDeviceCount > 0
    gpu_device = gpuDevice();
    fprintf('Using GPU: %s\n', gpu_device.Name);
    EEG.data = gpuArray(EEG.data);
end

% Make sure channel location info is available and skip steps if required:
chanwithlocs = find(cellfun(@(x) ~isempty(x),{EEG.chanlocs.X}));
if isempty(chanwithlocs)
    pipelineoptns.steps = intersect(pipelineoptns.steps,{...
        'downsample',...
        'filter',...
        'plotsnapshots',...
          },'stable');
    errorlogs   = {'No channel locs'};
else
    EEG = pop_select(EEG,'channel',chanwithlocs);
    errorlogs   = {''};
end

if isfield(EEG, 'setname') && ~isempty(EEG.setname)
    filename = EEG.setname;
else
    [~,filename] = fileparts(EEG.filename);
end

preprocess_log.filename         = {filename};
preprocess_log.steps            = {sprintf('%s,',pipelineoptns.steps{:})};

save_no     = 1;
plot_ver    = 1;
origEEG     = EEG;
stepsdone   = true(length(pipelineoptns.steps),1);

% Check and create a parallel pool if parfor is requested
if pipelineoptns.use_parfor
    if isempty(gcp('nocreate'))
        try
            parpool;
        catch ME
            warning(ME.identifier,'Could not start parallel pool. Using a standard for loop for plotting. Error: %s', ME.message);
            pipelineoptns.use_parfor = false;
        end
    end
end

tid = tic;
for step_no = 1:length(pipelineoptns.steps)
    try
        switch pipelineoptns.steps{step_no}
            case 'downsample'
                %% Downsample the data
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data); % ASR and ICA are often CPU-bound, so move data back
                end
                EEG = pop_resample(EEG,pipelineoptns.newsrate);
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
    
            case 'filter'
                %% Filtering
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                EEG = pop_eegfiltnew(EEG, ...
                    'locutoff',pipelineoptns.filterbandpass(1),...
                    'hicutoff',pipelineoptns.filterbandpass(2));
                for no = 1:length(pipelineoptns.filternotch)
                    EEG = pop_eegfiltnew(EEG, ...
                        'locutoff',pipelineoptns.filternotch{no}(1),...
                        'hicutoff',pipelineoptns.filternotch{no}(2),...
                        'revfilt',1);
                end
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
              
            case 'badchannel'
                %% Remove bad channels
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                chanlist = {EEG.chanlocs.labels}';
                EEGdata = EEG.data;
                if length(size(EEG.data)) == 3
                    tempEEG = accs_createEEGLABformat(EEGdata(:,:),EEG.srate,chanlist);
                    tempEEG.chanlocs = EEG.chanlocs;
                else
                    tempEEG = EEG;
                end
                switch pipelineoptns.badchanmethod 
                    case 1 % Using Clean_Raw
                        tempEEG = pop_clean_rawdata(tempEEG,...
                            'FlatlineCriterion',pipelineoptns.FlatlineCriterion,...
                            'ChannelCriterion',pipelineoptns.ChannelCriterion,...
                            'LineNoiseCriterion',pipelineoptns.LineNoiseCriterion,...
                            'Highpass','off','BurstCriterion','off','WindowCriterion','off',...
                            'BurstRejection','off','Distance','Euclidian');
                        [~,badchan_indx] = setdiff(chanlist,{tempEEG.chanlocs.labels}');                    
                    case 2 % Using statistical thresholds
                        % This part might need to be parallelized if abrl_cleanEEG supports it
                        noisyOut     = abrl_cleanEEG(EEGdata,EEG.srate,EEG.chanlocs,4);
                        badchan_indx = noisyOut.noisyChannels.all;
                end
                
                EEG          = pop_select(EEG,'nochannel',badchan_indx);
                %EEG.chanlocs = accs_generateChanlocs({EEG.chanlocs.labels}');
                preprocess_log.n_badchans           = length(badchan_indx);
                preprocess_log.badchans             = sprintf('%s,',chanlist{badchan_indx});
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
                
            case 'ica1_blink_ecg'    
                %% ICA-based Eye blink & ECG removal
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                chanlist = {EEG.chanlocs.labels}';
                EEGdata = EEG.data;           
                if ~any(contains(chanlist,pipelineoptns.ica1_eyechan))
                    [~,ica1_eyechan_indx] = intersect(...
						lower(chanlist),...
						lower({'Fp1','Fp2','AFz','Fz','F7','F8','AF3','AF4'}),...
						'stable');
					if ~isempty(ica1_eyechan_indx)
						pipelineoptns.ica1_eyechan = chanlist{ica1_eyechan_indx(1)};
					else
						pipelineoptns.ica1_eyechan = chanlist{1};
					end
                end
    
                [clean_EEGdata,icainfo] = accs_eyeblinkremoval(...
                    EEGdata(:,:),EEG.srate,EEG.chanlocs,...
                    pipelineoptns.ica1_eyechan,...
                    pipelineoptns.ica1_nepochs,...
                    pipelineoptns.ica1_nsteps,...
                    pipelineoptns.ica1_threshold,...
                    pipelineoptns.ica1_removeecg,...
                    pipelineoptns.ica1_removecomp...
                    );
                if length(size(EEG.data)) == 3
                    clean_EEGdata = reshape(clean_EEGdata,...
                        [EEG.nbchan,EEG.pnts,EEG.trials]);
                end
                EEG.data = clean_EEGdata;
                preprocess_log.ncompremoved         = icainfo.ncompremoved;
                preprocess_log.signalslost          = icainfo.signalslost;
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
        
            case 'ica2_other'    
                %% Further ICA based cleaning
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                if isempty(EEG.icaweights)      
                    chanlist = {EEG.chanlocs.labels}';
                    EEGdata = EEG.data;
                    if length(size(EEG.data)) == 3
                        tempEEG = accs_createEEGLABformat(EEGdata(:,:),EEG.srate,chanlist);
                        tempEEG.chanlocs = EEG.chanlocs;
                    else
                        tempEEG = EEG;
                    end
				    % High pass filter
				    tempEEG = pop_eegfiltnew(tempEEG, 'locutoff',1,'hicutoff',0,'plotfreqz',0);
                    
				    % ASR-based bad segment & bad channel removal
				    tempEEG = pop_clean_rawdata(tempEEG,...
                        'BurstRejection','on',...
                        'BurstCriterion',pipelineoptns.ica2_BurstCriterion);
					    
				    % Interpolate removed channel
                    tempEEG = pop_interp(tempEEG,EEG.chanlocs);  

                    % Take care of EEG.chanlocs getting deleted due to missing
                    % interpolation
                    if tempEEG.nbchan < length(tempEEG.chanlocs) && tempEEG.nbchan == length(tempEEG.icachansind)
                        tempEEG.chanlocs = origEEG.chanlocs(tempEEG.icachansind);
                    end
				    
				    % Run ICA
                    try
						tempEEG = pop_runica(tempEEG, ...
                            'icatype', 'binica',...
                            'extended',pipelineoptns.ica2_extended,...
                            'sphering',pipelineoptns.ica2_sphering);
					catch error5
						tempEEG = pop_runica(tempEEG, ...
							'icatype', 'runica',...
							'extended',pipelineoptns.ica2_extended,...
							'sphering',pipelineoptns.ica2_sphering);
					end
                
                    % Add ica weights to main EEG data
                    EEG.icawinv     = tempEEG.icawinv;
                    EEG.icaweights  = tempEEG.icaweights;
                    EEG.icachansind = tempEEG.icachansind;
                    EEG.icasphere   = tempEEG.icasphere;
                end
                EEG = pop_iclabel(EEG, 'default');
                [EEG,icainfo] = accs_autoICAremoval(EEG,...
                    pipelineoptns.ica2_threshold,...
                    pipelineoptns.ica2_removecomp,...
                    pipelineoptns.ica2_artefacts,...%{'Muscle','Eye','Heart','Line Noise','Channel Noise'}
                    pipelineoptns.ica2_maxcomp2rem,...
                    pipelineoptns.ica2_maxsig2rem...
                    );
                preprocess_log.ncompremoved         = preprocess_log.ncompremoved + icainfo.ncompremoved;
                preprocess_log.signalslost          = preprocess_log.signalslost + icainfo.signalslost;
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
        
            case 'interpolate'
                %% Interpolate bad channels
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                EEG = pop_interp(EEG,origEEG.chanlocs);
                
                % Take care of EEG.chanlocs getting deleted due to missing
                % interpolation
                if EEG.nbchan < length(EEG.chanlocs) && EEG.nbchan == length(EEG.icachansind)
                    EEG.chanlocs = origEEG.chanlocs(EEG.icachansind);
                end
			    if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
		    case 'asr'
                %% ASR on continuous data
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                EEG = pop_clean_rawdata(EEG,...
				    'BurstRejection','off',...
				    'BurstCriterion',pipelineoptns.asr_BurstCriterion,...
				    'WindowCriterion','off',...
                    'LineNoiseCriterion','off',...
                    'FlatlineCriterion','off',...
                    'ChannelCriterion','off');
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
    
            case 'epoch_badchannel'
                %% Epoch-level bad channel correction
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                if length(size(EEG.data)) == 3
                    epochdata = EEG.data;
				    [epochdata,~] = accs_badchandetection(epochdata,1,EEG.chanlocs);
                    EEG.data = epochdata;
                else
                    fprintf('\n**** SKIPPING | Not an Epoch File\n');
                    stepsdone(step_no) = false;
                    errorlogs = [errorlogs,{[pipelineoptns.steps{step_no},'Not an Epoch']}]; %#ok<AGROW>
                end
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
    
            case 'epoch_asr'
                %% Epoch-level ASR
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                if length(size(EEG.data)) == 2 || length(size(EEG.data)) == 3
                    epochdata = EEG.data;
                    state = accs_asr_calibrate(epochdata(:,:),EEG.srate,...
                        pipelineoptns.asr_epoch_window);
                    [clean_EEGdata,good] = accs_asr_epochcorrection(epochdata,state,...
                        pipelineoptns.asr_epoch_threshold,...
                        pipelineoptns.asr_epoch_window);
                    EEG.data = clean_EEGdata;
                
                    preprocess_log.asrdone              = mean(sum(good==0,2)/10);
                else
                    fprintf('\n**** SKIPPING | Not an Epoch File\n');
                    stepsdone(step_no) = false;
                    errorlogs = [errorlogs,{[pipelineoptns.steps{step_no},'Not an Epoch']}]; %#ok<AGROW>
                end
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
        
            case 'save'
                %% Save file
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                outputFileName = sprintf('%s_clean.set', filename);
                outputFilePath = fullfile(pipelineoptns.path_cleanfiles, outputFileName);
                outputFdtFilePath = fullfile(pipelineoptns.path_cleanfiles, [filename '_clean.fdt']);

                % Only proceed if neither file exists
                if ~exist(outputFilePath, 'file') && ~exist(outputFdtFilePath, 'file')
                    pop_saveset(EEG,...
                        'filepath',pipelineoptns.path_cleanfiles,...
                        'filename',sprintf('%s_clean.set',filename));
                    save_no = save_no + 1;
                    fprintf('Saved cleaned EEG: %s\n', outputFilePath);
                else
                    fprintf('Files already exist, skipping save:\n- %s\n- %s\n', outputFilePath, outputFdtFilePath);
                end

    
            case 'plotsnapshots'                 
                if pipelineoptns.use_gpu
                    EEG.data = gather(EEG.data);
                end
                chanlist = {EEG.chanlocs.labels}';
                if length(size(EEG.data)) == 2
                    epochs = eeg_regepochs(EEG,...
                        'recurrence',pipelineoptns.plot_epochlen,...
                        'limits',[0,pipelineoptns.plot_epochlen]);
                else
                    epochs = EEG;
                    pipelineoptns.plot_epochlen = epochs.xmax - epochs.xmin;
                end
                
                nepochs_perplot     = round(pipelineoptns.plot_windowsize/pipelineoptns.plot_epochlen);
                nepochs_allplot     = round(nepochs_perplot*pipelineoptns.plot_nsnapshots);
                startepoch          = max([round((epochs.trials/2)-(nepochs_allplot/2)),0]);
                
                % Parallelize plotting if parfor is enabled and there's a parallel pool
                if pipelineoptns.use_parfor && ~isempty(gcp('nocreate'))
                    parfor plot_no = 1:pipelineoptns.plot_nsnapshots
                        indx = ((1:nepochs_perplot)+((plot_no-1)*nepochs_perplot))+startepoch;
                        indx(indx>epochs.trials) = [];
                        fid = figure('Position',[1 1 1920 890],'visible',pipelineoptns.plot_show);
                        data2plot = epochs.data(:,:,indx);
                        accs_plotEEGwaveform(data2plot,epochs.srate,chanlist,75);
                        xlim([0,nepochs_perplot*pipelineoptns.plot_epochlen]);
                        xticklabels(round(indx*pipelineoptns.plot_epochlen));
                        xlabel('Time (s)');
                        title(sprintf('%s | Plot-%02i | Version-%02i',...
                            filename,plot_no,plot_ver),...
                            'Interpreter','none');
                        exportgraphics(fid,fullfile(pipelineoptns.path_plots,...
                            sprintf('%s_Plot%02i_Version%02i.png',...
                            filename,plot_no,plot_ver)));
                        close(fid);
                    end
                else
                    for plot_no = 1:pipelineoptns.plot_nsnapshots
                        indx = ((1:nepochs_perplot)+((plot_no-1)*nepochs_perplot))+startepoch;
                        indx(indx>epochs.trials) = [];
                        fid = figure('Position',[1 1 1920 890],'visible',pipelineoptns.plot_show);
                        data2plot = epochs.data(:,:,indx);
                        accs_plotEEGwaveform(data2plot,epochs.srate,chanlist,75);
                        xlim([0,nepochs_perplot*pipelineoptns.plot_epochlen]);
                        xticklabels(round(indx*pipelineoptns.plot_epochlen));
                        xlabel('Time (s)');
                        title(sprintf('%s | Plot-%02i | Version-%02i',...
                            filename,plot_no,plot_ver),...
                            'Interpreter','none');
                        exportgraphics(fid,fullfile(pipelineoptns.path_plots,...
                            sprintf('%s_Plot%02i_Version%02i.png',...
                            filename,plot_no,plot_ver)));
                        close(fid);
                    end
                end
                plot_ver = plot_ver + 1;
                if pipelineoptns.use_gpu && gpuDeviceCount > 0
                    EEG.data = gpuArray(EEG.data);
                end
        end
    catch error        
        stepsdone(step_no) = false;
        errorlogs = [errorlogs,{[pipelineoptns.steps{step_no},': ',error.message]}]; %#ok<AGROW>
        continue
    end  
end

% --- Finalize and write log file ---
if pipelineoptns.use_gpu
    EEG.data = gather(EEG.data); % Gather final data from GPU
end
pipelineoptns.steps = pipelineoptns.steps(stepsdone);
preprocess_log.steps = {strjoin(pipelineoptns.steps, ',')};
preprocess_log.duration = toc(tid);
preprocess_log.errorlogs = {strjoin(errorlogs, '; ')};
writetable(preprocess_log, fullfile(pipelineoptns.path_log, logfilename), 'WriteMode', 'append');