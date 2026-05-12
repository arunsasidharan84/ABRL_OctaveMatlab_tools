%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_cleaningEEGdata
%   -   Script that can be called from BESS for EEG cleaning
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Apr 2019; Arun Sasidharan, ABRL
% 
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

close all
clear all
clc
warning off
more off

%inputvar = argv();
%% Get inputs
try
    inputvar = argv();% Get input parameters from commandline
catch error1
    inputvar = [];
end

if ~isempty(inputvar) && ~isempty(strcmp(inputvar,'--force-gui'))
  % set files to clean
  file_list = inputvar;
else
  % set files to clean
  [file_list, rootDir, ~] = uigetfile({'*.edf'}, ...
          'Select .edf file(s) to clean', ...
          'MultiSelect', 'on');  
end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end

time_id = tic;

%% Set analysis criteria
fileexport 			= 1; % Whether to generate cleaned EDF file
applyfilter 		= 1; % Whether to apply band-pass filter
applyasr 			= 1; % Whether to apply ASR method
applyasrwindow 		= 1; % Whether to remove portions using ASR window method
applypreppipeline 	= 1; % Whether to apply ASR method
preppipeline_option = 3;


%% Load EEGLAB functions and filter function folder
eeglab('nogui')
eeglabpath              = which('eeglab'); 
eeglabpath              = fileparts(eeglabpath);
eeglabfilterfoldername  = dir([eeglabpath,'\plugins\firfilt*']);
if isfield(eeglabfilterfoldername,'folder')
	eeglabfilterfoldername = [eeglabfilterfoldername.folder,'\',eeglabfilterfoldername.name];
	addpath(eeglabfilterfoldername);
else
    eeglabfilterfoldername = eeglabfilterfoldername.name;
	addpath([eeglabpath,'\plugins\',eeglabfilterfoldername]);
end

%eeglabASRfoldername = dir([eeglabpath,'\plugins\clean_raw*']);
%if isfield(eeglabASRfoldername,'folder')
%	eeglabASRfoldername = eeglabASRfoldername.folder;
%	addpath(eeglabASRfoldername);
%else
%    eeglabASRfoldername = eeglabASRfoldername.name;
%	addpath([eeglabpath,'\plugins\',eeglabASRfoldername]);
%end



for file_no = 1:length(file_list) 
	
	% Initiating progress bar
	file_waitbar = waitbar(0,'Starting...','Name',...
		'EEG Cleaning');
	set(file_waitbar,'Position', [465, 400, 270, 80]) 
	
	[fileDir,fileName,fileExt]  = fileparts(file_list{file_no});
	fileName                    = [fileName,fileExt]; %#ok<AGROW>
	if ~exist('rootDir','var')
		rootDir = fileDir;
	end
    
	%outputfileName = strrep(fileName,'.edf','_cleaned.edf');
    outputfileName = fileName;
    try        	
        
        %% [1] Load the .edf file       
		waitbar(0/9,file_waitbar,'Loading EDF file');% Updating progress bar
		cd(rootDir)
        [EEG,data, header]  = accs_loadEDFtoEEG(fileName);
		orig_chanlist       = {EEG.chanlocs.labels};
		nbchan              = length(orig_chanlist);
		
        %% [2] Filter the data
        if applyfilter == 1
            waitbar(1/9,file_waitbar,'Band-pass filtering');% Updating progress bar        
            if floor(EEG.srate/2) > 50 
                EEG = pop_eegfiltnew(EEG,48,52,[], 1, [], 0);
            end
            EEG = pop_eegfiltnew(EEG,.5,min(75,floor(EEG.srate/3)),[], 0, [], 0);		
        end

        %% [3] Downsample the data
		waitbar(2/9,file_waitbar,'Downsampling');% Updating progress bar
        if EEG.srate/2 > 125
            EEG = pop_resample(EEG, floor(EEG.srate/2));
        end
        
        
        %% [4] Remove non EEG channels before applying ASR
		waitbar(3/9,file_waitbar,'Removing non-EEG channels');% Updating progress bar
        chanlist         = orig_chanlist;
        chan_nonEEG      = find(cellfun(@(x) numel(x),chanlist)<2);
        [~,chan_2remove] = intersect(chanlist,{'A1','A2'});         
        [~,chan_absent]  = accs_generateChanlocs(chanlist);% Add channel location
        EEG              = pop_select(EEG,'nochannel',unique([chan_absent,chan_2remove']));
        eeg_chanlist     = {EEG.chanlocs.labels};% update channel list
        eeg_chanloc      = EEG.chanlocs;
        
        %% [5] Automated bad channel/segments detection by prep_pipeline
		waitbar(4/9,file_waitbar,'Cleaning level 1: PrepPipeline');% Updating progress bar
        if applypreppipeline == 1
            % Re-reference to average reference
            EEG.data = bsxfun(@minus,EEG.data,mean(EEG.data));
            
            % Run prep_pipeline and get parameters
			noisyOut = accs_cleanEEG(EEG.data,EEG.srate,eeg_chanlist,preppipeline_option); 
            
            % Identify bad channels
            badchan_indx_prep = noisyOut.noisyChannels.all;
			
            % Identify the good and bad epochs
			[badepochs,goodmask] = accs_badsegmentdetection2(EEG.data,EEG.srate,noisyOut);
			badmask_indx  	= find(goodmask.high==0);
			goodmask_indx  	= find(goodmask.high==1);
			badepochs    	= badepochs.high;
            
            % Remove the bad channels
            EEG = pop_select(EEG,'nochannel',badchan_indx_prep); EEG = EEG(:);
        else
			goodmask_indx 	= [1:EEG.pnts];
			badepochs 		= [];
        end
        chanlist = {EEG.chanlocs.labels};% update channel list
       
        %% [6] Automated bad data correction by ASR
		waitbar(5/9,file_waitbar,'Cleaning level 2: ASR');% Updating progress bar
        cleanEEG = EEG;
        if applyasr == 1
            try
                load(strrep(fileName,'.edf','_ASRcalibration.mat'));% Load calibratiion data if already computed    
            catch
                state = axx_asr_calibrate(cleanEEG.data(:,goodmask_indx),cleanEEG.srate,10);% Get calibration from good portions of data
            end
            [cleandata,outstate] = axx_asr_process(cleanEEG.data,cleanEEG.srate,state);% Clean outlier portions by artefact subspace reconstruction
			cleandata(:,[1:end-(0.25*EEG.srate)]) = cleandata(:,((0.25*EEG.srate)+1:end));% Adjust for the "lookup" time shift
			cleandata(:,[end-(0.25*EEG.srate):end]) = 0;
			
            cleanEEG.data = cleandata;
            
            if applyasrwindow == 1
                state = axx_asr_calibrate(cleandata,cleanEEG.srate,10);
                [~,sample_mask] = axx_clean_windows(cleandata,cleanEEG.srate);% Identify and Prune high power artefact windows
                badepochs_asr   = reshape(sample_mask,cleanEEG.srate,length(sample_mask)/cleanEEG.srate)';
                badepochs_asr   = find(badepochs_asr(:,1)==0);
                %badepochs      = union(badepochs,badepochs_asr);
                badepochs       = badepochs_asr;
                
%                 pruneddata = zeros(size(cleandata));
%                 pruneddata(:,sample_mask) = cleandata(:,sample_mask);
%                 cleanEEG.data = pruneddata;
            end
        end
        
        % Get the bad channel list
        if isfield(cleanEEG.etc,'clean_channel_mask')
            badchan_indx_ASR = find(cleanEEG.etc.clean_channel_mask==0);
        else
            badchan_indx_ASR = [];
        end
        goodchan_indx_ASR = setdiff([1:length(chanlist)],badchan_indx_ASR);
        chanlist          = {cleanEEG.chanlocs.labels};% update channel list

        goodchannels = chanlist;
        [badchannels,badchan_indx] = setdiff(orig_chanlist,chanlist);

        %% [7] Interpolate bad channels
		waitbar(6/9,file_waitbar,'Interpolating bad channels');% Updating progress bar
        cleanEEG = pop_interp(cleanEEG, eeg_chanloc,'spherical');
        chanlist = {cleanEEG.chanlocs.labels};% update channel list
		
		%% [8] Re-referencing data
		waitbar(7/9,file_waitbar,'Re-referecing to avg of all channels');% Updating progress bar
		cleanEEG = pop_reref(cleanEEG, []);

		%% [9] Export cleaned data and creating .rej file for BESS
		waitbar(8/9,file_waitbar,'Exporting the data & closing');% Updating progress bar
		
        % Correct the header 
        newdata = cell(1,length(chanlist));
        for chan_no = 1:length(chanlist)
            newdata{chan_no} = double(cleanEEG.data(chan_no,:))';
        end
        newheader = header;
        newheader.length        = 512 + 256*length(chanlist);
        newheader.channels      = length(chanlist);
        newheader.labels        = chanlist;
        newheader.transducer    = repmat(newheader.transducer(1),length(chanlist),1);
        newheader.units     = repmat(newheader.units(1),length(chanlist),1);
        newheader.physmin   = repmat(newheader.physmin(1),length(chanlist),1); 
        newheader.physmax   = repmat(newheader.physmax(1),length(chanlist),1); 
        newheader.digmin    = repmat(newheader.digmin(1),length(chanlist),1); 
        newheader.digmax    = repmat(newheader.digmax(1),length(chanlist),1); 
        newheader.prefilt   = repmat(newheader.prefilt(1),length(chanlist),1);

        newheader.samplerate = repmat(cleanEEG.srate,length(chanlist),1);
		
        if fileexport == 1
            % Export as EDF
            accs_SaveEDF(outputfileName, newdata, newheader); 
        end
        
        % Create a .rej file with bad epochs marked from asr algorithm
		badepochs = badepochs-1;% Because BESS epoch count starts from "0"
		bess_createRejFile(badepochs,fileName);
		
		% Create a .badCh file with bad channels listed
		bess_createBadChFile(badchan_indx,nbchan,fileName);
        
    catch error
        
        close(file_waitbar);
        % Update error
        sprintf('%s\tError: %s\n',fileName,error.message);
        
        continue
    end
    close(file_waitbar);
end