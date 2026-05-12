function bess_createWaveformAscii(filename,EEGdata,srate,chanlist)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importWaveformAscii
%   - To export EEG data as ASCII for importing into BESS's Waveform Plot
% 
% Usage: bess_createWaveformAscii(filename,EEGdata,srate,chanlist)
% 
% Inputs:
%   filename = file name to be saved as
%   EEGdata  = [nchan x nsamples]
%   srate    = sampling rate
%   chanlist = string array of channel list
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

%% Open a text file
fileID = fopen(filename,'w');

%% Add a header info
fprintf(fileID,'\r\nBESS Text Export file		File: \r\n');

%% Add channel info with time
nbchan  = size(EEGdata,1);
nbpts   = size(EEGdata,2);
times   = (1:nbpts)/srate;
for chan_no = 1:nbchan
    fprintf(fileID,'%s(%1.2f-%1.2f)\r\n',chanlist{chan_no},times(1)+0.01,times(end)+0.01);
end

%% Add Sampling rate and sample count info
fprintf(fileID,'SamplingRate = %i, Sample Count = %i\r\n\r\n',srate,nbpts);

%% Add the channels values
formatspec = repmat('%1.3f\t',1,nbchan);
formatspec = [formatspec,'\r\n'];
for sample_no = 1:nbpts
    fprintf(fileID,formatspec,EEGdata(:,sample_no));
end

%% Close the text file
fclose(fileID);