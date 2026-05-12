function [sleepData] = accs_sleep_StageListCreator(input_fileName)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_sleep_StageListCreator
%
% Center for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Purpose:  To extract sleep stage scorings from EDF scoring files created
%           using POLYMAN/BESS and assigns them to each 30s epoch
% 
% Usage: output_fileName = accs_sleep_StageListCreator(input_fileName)
% 
% Inputs:
%   input_fileName    = [string] unique part of the .edf file name to be imported
% 
% Outputs:
%   sleepData         = [MATLAB Structure] containing stage list
% 
% Dependant functions:
%   'accs_ReadEDF'
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 06 MAR 2013; Dr Arun Sasidharan, Nphy, NIMHANS
% 
% Copyright (C) 2013 NPHY, NIMHANS, Bengaluru, India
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
% 
% Modified on: 11 March 2013; by Dr Arun Sasidharan; 
%   - Removed the separation into separate column vectors
% 
% Modified on: 05 May 2013; by Dr Arun Sasidharan; 
%   - Changed delimiter to comma as batch conversion of scorings from EDF 
%   are in CSV format; Bug fixes
% 
% Modified on: 11 May 2013; by Dr Arun Sasidharan; 
%   - Incorporated EDF to ASCII conversion step 
%   (Ref: NIMHANS_EDF_to_ASCII_BatchConvertor ver 1.0) 
%   and then removed ASCII files not containing sleep annotations
% 
% Modified on: 30 March 2014; by Dr Arun Sasidharan; 
%   - Added provision for scorings with movements scored and assign  
%   appropriate sleep stage for that epoch 
% 
% Modified on: 04 Nov 2014; by Dr Arun Sasidharan; 
%   - Made changes to run as a function
% 
% Modified on: 28 Oct 2015; by Dr Arun Sasidharan; 
%   - Added output filename as an output.
% 
% Modified on: 10 Jan 2018; by Dr Arun Sasidharan;  
%   - Now reads annotations using ReadEDF.m
% 
% Modified on: 29 Sep 2019; by Dr Arun Sasidharan;  
%   - Now creates a MATLAB structure with stage list directly from EDF file
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Read annotations using accs_ReadEDF.m
[~, header] = accs_ReadEDF(input_fileName);
[~,subject_Name] = fileparts(input_fileName); 

nepochs = round((header.annotation.starttime(end) + header.annotation.duration(end))/30);
sleepData.subjectName = subject_Name;
sleepData.sleepStage_list = cell(nepochs,1);

%% Loop for each row    
epoch_no = 1;                                                           % Initialize the epoch number
for event_no = 1:length(header.annotation.event)
    duration = header.annotation.duration(event_no);
    annotation = header.annotation.event{event_no};

    % If scored as 'Movement', assign the current epoch same as next
    %   epoch's stage. Ref: AASM-2012.
    if strcmp(header.annotation.event{event_no},'Movement time')
        annotation = header.annotation.event{event_no+1};       
    end
    
    annotation = strrep(annotation,'Sleep stage ','');
    if rem(duration,30)==0                                             % Make sure that duration of annotation is a multiple of 30s (i.e. sleep stage)
        nStageEpochs = duration/30;                                     % Number of times the epoch is repeated 

        %% Write the sleep stage as a single line for each 30s epoch
        for n = 1:nStageEpochs
            sleepData.sleepStage_list{epoch_no} = annotation;
            epoch_no = epoch_no+1;                                      % Increment the Epoch number
        end
    end
end

while isempty(sleepData.sleepStage_list{end})
	sleepData.sleepStage_list(end) = [];
end

%% END
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%