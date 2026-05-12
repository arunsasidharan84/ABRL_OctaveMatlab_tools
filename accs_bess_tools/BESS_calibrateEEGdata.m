%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_calibrateEEGdata
%   -   Script that can be called from BESS for getting calibration
%       parameters from EEG data
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: May 2019; Arun Sasidharan, ABRL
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

inputvar = argv();
%% Get inputs
try
    inputvar = argv();% Get input parameters from commandline
catch error1
    inputvar = [];
end

if ~isempty(inputvar) && ~isempty(strcmp(inputvar,'--force-gui'))
  % set files to calibrate
  file_list = inputvar;
else
  % set files to calibrate
  [file_list, rootDir, ~] = uigetfile({'*.edf'}, ...
          'Select .edf file(s) to calibrate', ...
          'MultiSelect', 'on');  
end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end

time_id = tic;

%% Load EEGLAB functions and filter function folder
eeglab('nogui')
eeglabpath = which('eeglab'); 
eeglabpath = fileparts(eeglabpath);
eeglabfilterfoldername = dir([eeglabpath,'\plugins\firfilt*']);
if isfield(eeglabfilterfoldername,'folder')
	eeglabfilterfoldername = eeglabfilterfoldername.folder;
	addpath(eeglabfilterfoldername);
else
    eeglabfilterfoldername = eeglabfilterfoldername.name;
	addpath([eeglabpath,'\plugins\',eeglabfilterfoldername]);
end

for file_no = 1:length(file_list) 
	
	% Initiating progress bar
	file_waitbar = waitbar(0,'Starting...','Name',...
		'EEG Calibration');
	set(file_waitbar,'Position', [465, 400, 270, 80]) 
	
	fileName = file_list{file_no};
	[fileDir,fileName,fileExt] = fileparts(file_list{file_no});
	fileName = [fileName,fileExt];
	if ~exist('rootDir')
		rootDir = fileDir;
	end
    
	outputfileName = strrep(fileName,'.edf','_ASRcalibration.mat');
    try        	
        
        %% [1] Load the .edf file       
		waitbar(0/4,file_waitbar,'Loading EDF file');% Updating progress bar
		cd(rootDir)
        [EEG,data, header] = accs_loadEDFtoEEG(fileName);
		orig_chanlist = {EEG.chanlocs.labels};
		nbchan = length(orig_chanlist);
		
        %% [2] Remove non EEG channels before applying ASR
		waitbar(1/4,file_waitbar,'Removing non-EEG channels');% Updating progress bar
        chanlist = orig_chanlist;
        chan_nonEEG = find(cellfun(@(x) numel(x),chanlist)<2);
        [~,chan_2remove] = intersect(chanlist,{'A1','A2'});         
        [~,chan_absent] = accs_generateChanlocs(chanlist);% Add channel location
        EEG = pop_select(EEG,'nochannel',unique([chan_absent,chan_2remove',chan_nonEEG']));
        eeg_chanlist = {EEG.chanlocs.labels};% update channel list
        eeg_chanloc = EEG.chanlocs;
        
        %% [3] Get calibration from good portions of data by ASR
		waitbar(2/4,file_waitbar,'Calibration using ASR');% Updating progress bar
        cleanEEG = EEG;
        state = axx_asr_calibrate(cleanEEG.data,cleanEEG.srate,10);  
        
        %% [4] Saving the calibration parameters
        waitbar(3/4,file_waitbar,'Done');% Updating progress bar
        save(outputfileName, 'state','-v7');   
                
    catch error
        
        % Update error
        sprintf('%s\tError: %s\n',fileName,error.message);
        
        continue
    end
end
close(file_waitbar)