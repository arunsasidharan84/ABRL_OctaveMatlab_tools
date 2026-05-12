%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_loadingEEGdata
%   -   Script that can be called from BESS for loading EEG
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

%% Get inputs
try
    inputvar = argv();% Get input parameters from commandline
catch error1
    inputvar = [];
end

if ~isempty(inputvar) && ~isempty(strcmp(inputvar,'--force-gui'))
  % set files to load
  file_list = inputvar;
elseif ~exist('file_list','var')
  % set files to load
  [file_list, rootDir, ~] = uigetfile({'*.edf'}, ...
          'Select .edf file(s) to load', ...
          'MultiSelect', 'on');  
end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end

time_id = tic;


for file_no = 1:length(file_list) 
	
	% Initiating progress bar
	file_waitbar = waitbar(0,'Starting...','Name',...
		'EEG Loading');
	set(file_waitbar,'Position', [465, 400, 270, 80]) 
	
	fileName = file_list{file_no};
	[fileDir,fileName,fileExt] = fileparts(file_list{file_no});
	fileName = [fileName,fileExt];
	if ~exist('rootDir')
		rootDir = fileDir;
	end

    try        	
        
        %% [1] Load the .edf file       
		waitbar(0/1,file_waitbar,'Loading EDF file');% Updating progress bar
		cd(rootDir)
        [EEG,data, header] = accs_loadEDFtoEEG(fileName);
		chanlist = {EEG.chanlocs.labels};
        waitbar(1/1,file_waitbar,'Done...');% Updating progress bar
		
    catch error
        
        % Update error
        sprintf('%s\tError: %s\n',fileName,error.message);
        
        continue
    end
end
close(file_waitbar)
clear('fileDir','file_list','file_no','fileExt','file_waitbar','inputvar','time_id');