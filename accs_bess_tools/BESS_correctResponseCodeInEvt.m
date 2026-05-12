%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_correctResponseCodeInEvt
%   - To correct event makers in digital event file when response code and
%     stim code are same
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2019; Arun Sasidharan, ABRL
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

%% Select Annotation files of different subjects 
[file_list,inputDir] = uigetfile({'*_DigitalEvent.txt'},...
    'Select the Diginat Event files',...
    'MultiSelect','on');
if ischar(file_list) == 1
    file_list = {file_list};
end
cd(inputDir);

for file_no = 1:length(file_list)
    evt_filename = file_list{file_no};
       
    %% Read the event data
    fid = fopen(evt_filename,'r');
    eventdata = textscan(fid, '%s%s%s%s%s', 10000,...
        'ReturnOnError', false,'Delimiter', '\t','HeaderLines',0,'EndOfLine','\n');
    fclose(fid);
    eventdata = [eventdata{:}];
    
    %% Correct response codes
    prestim_code = '9';
    prestim_indx = find(strcmp(eventdata(:,2),prestim_code));
    for prestim_no = 1:length(prestim_indx)
        if prestim_no ~= length(prestim_indx)
            event_list = (prestim_indx(prestim_no)+2:prestim_indx(prestim_no+1)-1);
        else
            event_list = (prestim_indx(prestim_no)+2:size(eventdata,1));
        end
        wrong_code = 0;
        for list_no = 1:length(event_list)          
            event_code = str2double(eventdata{event_list(list_no),2});
            if event_code > 500 && event_code < 510 
                eventdata{event_list(list_no),2} = num2str(event_code + 500);
            end
        end
    end
%         increm_no = 1;
%         event_code = str2num(eventdata{prestim_indx(prestim_no)+increm_no,2});
%         while event_code ~= 9
            
    
    %% Re-write the event data
    fid = fopen(evt_filename,'w');
    for event_no = 1:size(eventdata,1)
        fprintf(fid,'%s\t%s\t%s\t%s\t%s\n',eventdata{event_no,:});
    end
    fclose(fid);
    
    sprintf('%i\t',file_no)
    if rem(file_no,10) == 0
        sprintf('\n')
    end
end