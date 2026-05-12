%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_extract_audiotimings
%   - To extract audio timings from .wmv files and generate event file
%     (video files synched to EEG recording in BESS)
% 
% Dependency:  requires 'accs_SplitVec' function
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 01 Feb 2018; Arun Sasidharan, ABRL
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
close all
clear all

%% Select the audio file
[audiofile, audioDir, ~] = uigetfile({'*.wmv'}, ...
          'Select .wav file', ...
          'MultiSelect', 'off'); 

%% Import the file
cd(audioDir)
% Data = importdata(audiofile);
% values = Data.data(:,1);
% fs = Data.fs;
[Data,fs] = audioread(audiofile);
values = abs(Data(:,1));% Get the values of first channel of stereo data 

%% Get sampleindx of the audio stimuli
% threshold = median(values);
% threshold = threshold + 0.5*threshold;
threshold = 0.70;
[starts,ends] =...
    accs_SplitVec(find(values>threshold),@(x) diff(x(:,1)-(1:length(x))')>200,...
    'firstval','lastval');
duration = ends-starts;

%% Get audio with duration > 0.025secs
starts(duration<(0.025*fs)) = [];
ends(duration<(0.025*fs)) = [];
duration(duration<(0.025*fs)) = [];

%% Plot for troubleshooting
% Convert to seconds
% starttime = starts/fs;
% durationtime = duration/fs;
% detection1 = 250;
% detection2 = 285;
% figure;plot([detection1:1/fs:detection2],values(fs*detection1:fs*detection2));
n_detections = length(starts);
detection_no = randi(n_detections,1);
figure;plot(values(starts(detection_no)-(0.25*fs):ends(detection_no)+(0.25*fs)));
hold on
text((0.25*fs),1,sprintf('\\downarrow detection%02i',detection_no),'FontSize',18);
ylim([0 1]);



%% Write events to a digital event file
fid = fopen([audiofile(1:strfind(audiofile,'__Video')-1),'_fromvideo.evt'],'w');
fprintf(fid,'number\ttype\tlatency\turevent\tduration\n');
for stim_no = 1:length(duration)
    fprintf(fid,'%i\taudio_%02i\t%f\t%i\t0\n',stim_no,stim_no,starts(stim_no)/fs,stim_no);
end
fclose(fid);

