function accs_sleep_ScoringEDFCreator(sleepStage_list,output_fileName,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_sleep_ScoringEDFCreator
%
% Center for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Purpose:  To save sleep stage scorings (of 30s epochs) as 
%           EDF scoring files that can be read using POLYMAN/BESS 
% 
% Usage: accs_sleep_ScoringEDFCreator(sleepStage_list,output_fileName,startdate,starttime)
% 
% Inputs:
%   sleepData         = [Cell list] sleep stage scorings (of 30s epochs)
%   output_fileName   = [string] .edf file name to be saved as
%
% Optional Inputs:
%   startdate    = recording start date (default = '01.01.00')
%   starttime    = recording start time (default = '00.00.00') 
% 
% Dependant functions:
%   'accs_createEDFheader','accs_SaveEDF'
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 28 JUL 2021; Dr Arun Sasidharan, 
%       Center for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Copyright (C) 2021 Center for Consciousness Studies, Neurophysiology, NIMHANS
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

if ~isempty(varargin{1})
    startdate = varargin{1};
else
    startdate = '01.01.00';
end
if ~isempty(varargin{2})
    starttime = varargin{2};
else
    starttime = '00.00.00';
end

events_type         = {}; 
events_latency      = []; 
stage_no        = 1;
prev_type       = '';
while stage_no <= length(sleepStage_list)
    if ~strcmp(sleepStage_list{stage_no},prev_type)
        events_type = [events_type;{['Sleep stage ',sleepStage_list{stage_no}]}]; %#ok<AGROW>
        events_latency = [events_latency;(stage_no-1)*30]; %#ok<AGROW>
    end
    prev_type    = sleepStage_list{stage_no};
    stage_no = stage_no + 1;
end
events_duration = [diff(events_latency);30];

%% Generate header with the sleep stage annotations
header = accs_createEDFheader(0,[],{},events_type,events_latency,events_duration);
header.startdate          = startdate;
header.starttime          = starttime;

%% Create EDF file
accs_SaveEDF(output_fileName, {}, header);