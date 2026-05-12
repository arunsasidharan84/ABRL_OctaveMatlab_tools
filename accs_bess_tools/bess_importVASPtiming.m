function [Eventdata] = bess_importVASPtiming(filename, exportoption)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importVASPtiming
%   - To import event timings from BESS VASP file into EEGLAB's event
%   structure
% 
% Usage: Eventdata = bess_importVASPtiming(filename)
% 
% Optional Input:
%       exportoption =  1 - Export event structure as .evt file
%                       0 - No export (Default)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jul 2019; Arun Sasidharan, ABRL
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
  
%% Initialize variables.
if nargin<=2
    exportoption = 1;
end
noofevents = 20000;

formatSpec = '#Time:%f\tDigitalEvent:%f';
    
fileID = fopen(filename,'r');
data = textscan(fileID, formatSpec, noofevents,'Delimiter',{'\t'},'ReturnOnError', true,'HeaderLines',2);
fclose(fileID);

noofevents = length(data{1});
Eventdata = [];
for event_no = 1:noofevents
    Eventdata(event_no).number    = event_no;
    Eventdata(event_no).type      = data{2}(event_no);
    Eventdata(event_no).latency   = data{1}(event_no)*1000;
    Eventdata(event_no).urevent   = event_no;
    Eventdata(event_no).duration  = 1;
end

if exportoption == 1
    evt_filename = strrep(filename,'.txt','.evt');
    fid = fopen(evt_filename,'w');
    fprintf(fid,'number\ttype\tlatency\turevent\tduration\n');
    for event_no = 1:noofevents
        fprintf(fid,'%i\t%i\t%f\t%i\t%f\n',...
            Eventdata(event_no).number,...
            Eventdata(event_no).type,...
            Eventdata(event_no).latency/1000,...
            Eventdata(event_no).urevent,...
            Eventdata(event_no).duration);
    end
    fclose(fid);
end