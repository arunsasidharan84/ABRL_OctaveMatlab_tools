%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_createEvtFromAnnotation
%   - To take event makers from annotation file and save it in .evt file
%     BESS reads numerical event markers in .evt file when importing EDF 
%     files and embeds them as digital markers required for ERP analysis.
%   - This is useful when EDF is re-imported to BESS (Annotations in EDF 
%     are stored as annotations in BESS)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2018; Arun Sasidharan, ABRL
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

clear all
close all

%% Select Annotation files of different subjects 
[file_list,inputDir] = uigetfile({'*_Annotation.txt'},...
    'Select the Annotation files',...
    'MultiSelect','on');
if ischar(file_list) == 1
    file_list = {file_list};
end
cd(inputDir);

for file_no = 1:length(file_list)
    annotation_filename = file_list{file_no};
    evt_filename = strrep(annotation_filename,'_Annotation.txt','.evt');
    
    %% Read the event data
    fid = fopen(annotation_filename,'r');
    eventdata = textscan(fid, '%s%s%s%s%s', 10000,...
        'ReturnOnError', false,'Delimiter', '\t','HeaderLines',0,'EndOfLine','\n');
    fclose(fid);
    eventdata = [eventdata{:}];
    
    %% Re-write the event data
    fid = fopen(evt_filename,'w');
    for event_no = 1:size(eventdata,1)
        if event_no == 1
            eventdata{event_no,2} = 'type';
        end
        eventdata{event_no,2} = strrep(eventdata{event_no,2},'#E','');
        fprintf(fid,'%s\t%s\t%s\t%s\t%s\n',eventdata{event_no,:});
    end
    fclose(fid);
    
    sprintf('%i\t',file_no)
    if rem(file_no,10) == 0
        sprintf('\n')
    end
end