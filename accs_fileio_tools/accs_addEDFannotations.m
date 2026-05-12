function [annotation] = accs_addEDFannotations(events,annotation)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_addEDFannotations
%       - To create a default data cell array for EDF/EDF+ format (http://www.edfplus.info/)
% 
% Usage: [annotation] = accs_addEDFannotations(events) 
% 
% Inputs:
%		events      = structure with 'latency', 'duration' and 'eventname'
%                     fields - that need to be added to annotation
%		annotation  = structure that is compatible with accs_SaveEDF's 
%                     header format
% 
% Outputs:
%		annotation  = updated structure that is compatible with accs_SaveEDF's 
%                     header format 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Oct 2019; Arun Sasidharan, ABRL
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

if ~exist('annotation','var')
    annotation.event       = {};
    annotation.starttime   = [];
    annotation.duration    = [];
    annotation.data        = {};
end

for event_no = 1:length(events)
    annotation.event{1,end+1}       = events(event_no).eventname;
    annotation.starttime(end+1,1)   = events(event_no).latency;
    annotation.duration(end+1,1)    = events(event_no).duration;
    
    if events(event_no).duration > 0
        annotation.data{1,end+1} = sprintf('+%1.3f%s%1.3f%s%s%s',events(event_no).latency,char(29),events(event_no).duration,char(29),events(event_no).eventname,char(29));
    else
        annotation.data{1,end+1} = sprintf('+%1.3f%s%s%s',events(event_no).latency,char(29),events(event_no).eventname,char(29));
    end
end