function [EEG,data,header] = accs_loadEDFtoEEG(filename,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_loadEDFtoEEG
%
% ABRL, Axxonet System Technologies Pvt Ltd.
%   - To import EDF data into EEGLAB structure
% 
% Usage:
%   >> EEG = accs_loadEDFtoEEG(filename)
%
% Inputs:
%   filename    = [string] name of the .edf file to be imported
% 
% Optional Input:
%   importoption =  2 : channel data with annotations/events (default) 
%                   1 : channel data without annotations
% 
% Outputs:
%   EEG         = [structure] in EEGLAB format
%   data 		= accs_ReadEDF's EEG data (channel x timepoints)
%   header		= accs_ReadEDF's EEG header
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 18 MAY 2017; Arun Sasidharan, ABRL
% Modified on 29 JUN 2017 by Dr Arun Sasidharan; 
%   - Added provision to remove channels with differring sampling rate
%   - Removes EEG prefix from channel names (if present)
% 
% Copyright (C) 2017 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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
% Modified on 15-03-2019 by Dr Arun Sasidharan
% 	- added "data" & "header" as outputs
% Modified on 02-07-2019 by Dr Arun Sasidharan
% 	- added reading of annotations into event structure
% Modified on 01-08-2019 by Dr Arun Sasidharan
% 	- gets event duration from annotations
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin == 2
    importoption = varargin{1};
else
    importoption = 2;
end

% Make sure the filename is extracted
[rootDir,filename,~] = fileparts(filename);

% Load EDF
[data, header] = accs_ReadEDF(fullfile(rootDir,[filename,'.edf']),importoption);

% Get channel info
chanlist = header.labels;
chanlist = cellfun(@(x) strrep(x,'-RF',''),chanlist,'UniformOutput',false);
chanlist = cellfun(@(x) strrep(x,'EEG ',''),chanlist,'UniformOutput',false);

% Remove channels differing from the rest
srate = header.samplerate;% divide by data block duration
chan2remove = find(srate~=median(srate));% Remove channels with srate differing from the rest
chan2remove = [chan2remove,find(strcmp(chanlist,'MK'))]; % Remove channels that are for event marker (e.g. MK in Galileo)
chan2remove = [chan2remove,find(cellfun(@(x) length(x)<2,chanlist))];% remove channels names with <2 chars
chan2remove = unique(chan2remove); % remove duplicates
chanlist(chan2remove) = [];
data(chan2remove) = [];
EEGdata = single(cell2mat(data)');

% Get samplig rate
srate = median(srate);

% Get annotation
annotation = header.annotation;

% Create EEG structure
EEG = accs_createEEGLABformat(EEGdata,srate,chanlist,annotation,filename);

% Get subject name or details
subjname   = regexp(header.patientID,' ','split');
rec_detail = regexp(header.recordID,' ','split');
if sum(strncmp(rec_detail,'BESS',4))>0 && length(subjname)>7
    subjname = subjname{8};
else
    subjname = subjname{1};
end   
EEG.subject         = subjname;


