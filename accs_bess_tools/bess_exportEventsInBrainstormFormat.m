function [Eventdata] = bess_exportEventsInBrainstormFormat(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_exportEventsInBrainstormFormat
%   - To export events exported by BESS to Brainstorm compatable .mat
%     format
% 
% Usage: [Eventdata] = bess_exportEventsInBrainstormFormat(filename)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jul 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2018 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

Eventdata       = bess_importEventAscii(filename);
[~,filename]    = fileparts(filename);

eventNames      = Eventdata.type;
eventLatency    = Eventdata.latency;

% Remove file path from annotations
for event_no = 1:length(eventNames)
    eventNames{event_no}(strfind(eventNames{event_no},':\')-2:end) = [];
    eventNames{event_no} = strrep(eventNames{event_no},'#','');
end

% Create brainstorm event structure
eventgroups = unique(eventNames);
events = struct();
for event_no = 1:length(eventgroups)
    event_indx = strcmp(eventNames,eventgroups{event_no});

    events(event_no).label = eventgroups{event_no};
    events(event_no).color = [0.5,0.5,0.5];
    events(event_no).epochs = ones(1,sum(event_indx));
    events(event_no).times = eventLatency(event_indx);
    events(event_no).reactTimes = [];
    events(event_no).select = 1;
end     

save(['events_',filename,'.mat'],'events');