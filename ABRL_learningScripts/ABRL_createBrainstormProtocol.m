%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_createBrainstoromProtocol
%   -   Script to create Brainstorm protocol from EDF files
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

clear all
close all

%% Get user inputs %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
response = accs_inputgui('geometry', {1 1 1 1 [1 1 1] [1 1 1] [1 3]},'uilist',{...
    {'style','text','string','Name of Brainstorm Protocol (no spaces, no weird characters...)'},...
    {'style','edit','string',''},...
    {'style','text','string','List of events to import (separated by comma)'},...
    {'style','edit','string','#E101,#E102'},...
    {'style','text','string','Epoch start (s)'},{'style','text','string','Epoch end (s)'},{'style','text','string','sub-epoch size (s)'},...
    {'style','edit','string','-1'},{'style','edit','string','2'},{'style','edit','string','1'},...
    {'style','text','string','Select .edf file(s)'},...
    {'style','pushbutton','string','Click to Select','Callback', '[file_list, eegDir, ~] = uigetfile({''*.edf''},''MultiSelect'',''on'');'},...
    });
ProtocolName    = response{1};
event_list      = regexp(response{2},',','split');

epoch_start     = str2double(response{3});
epoch_end       = str2double(response{4});
epoch_length    = epoch_end - epoch_start; 
subepoch_size   = floor(str2double(response{5})); 
if subepoch_size == 0;subepoch_size = 1; end 
subepoch_starts = [epoch_start:subepoch_size:epoch_end-subepoch_size];

% Take care of single file selection
if ischar(file_list) == 1
    file_list = {file_list};
end

%% Create Protocol %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Start brainstorm without the GUI
if ~brainstorm('status')
    brainstorm nogui
end
% Delete existing protocol
gui_brainstorm('DeleteProtocol', ProtocolName);
% Create new protocol
gui_brainstorm('CreateProtocol', ProtocolName, 1, 1);% UseDefaultAnat = 1 & UseDefaultChannel = 1
% Start a new report
bst_report('Start');


%% Create link to raw file %%%%%%%%%%%%%
for file_no = 1:length(file_list)
    filename = file_list{file_no};
    SubjectName = filename(1:end-4);
    SubjectName = strrep(SubjectName,'_cleaned','');
    
    % Create an event file (.mat) in Brainstorm Format
    cd(eegDir);
    Eventdata = bess_exportEventsInBrainstormFormat([SubjectName,'.txt']);
    
    RawFile = [eegDir,filename];
    EventFile = [eegDir,'events_',SubjectName,'.mat'];
    sFiles = [];   
    
    % Import segments around the events
    for event_no = 1:length(event_list)
        sFiles = [];
        sFiles = bst_process('CallProcess', 'process_import_data_event', sFiles, [], ...
            'subjectname',      SubjectName, ...
            'datafile',         {{RawFile}, 'EEG-EDF'}, ...
            'condition',        event_list{event_no}, ...
            'eventname',        event_list{event_no}, ...
            'epochtime',        [epoch_start, epoch_end], ...
            'channelreplace',   0, ...
            'createcond',       1, ...
            'ignoreshort',      1, ...
            'ignoreshort',      1, ...
            'usectfcomp',       1, ...
            'usessp',           1, ...
            'freq',             [], ...
            'baseline',         []);
        
        if event_no == 1
            % Process: Add EEG positions
            sFiles = bst_process('CallProcess', 'process_channel_addloc', sFiles, [], ...
                'usedefault',  39, ...  % Colin27: Neuroscan Quik-cap 64
                'fixunits',    1, ...
                'vox2ras',     1);
        end
        if subepoch_size > 1  
            sFiles = bst_process('CallProcess', 'process_import_data_time', sFiles, [], ...
                'subjectname', SubjectName, ...
                'condition',   '', ...
                'timewindow',  [], ...
                'split',       subepoch_size, ...
                'ignoreshort', 1, ...
                'usectfcomp',  1, ...
                'usessp',      1, ...
                'freq',        [], ...
                'baseline',    []);
        end
    end
end