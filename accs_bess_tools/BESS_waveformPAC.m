%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_waveformPAC
%   -   Script that can be called from BESS for phase amplitude coupling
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

%clc
%warning off
%more off

%inputvar = argv();
%% Get inputs
try
    inputvar = argv();% Get input parameters from commandline
catch error1
    inputvar = [];
end

if ~isempty(inputvar) && sum(strcmp(inputvar,'--force-gui')) == 0
  % set files to clean
  file_list = inputvar;
else
  % set files to clean
  [file_list, rootDir, ~] = uigetfile({'*.txt'}, ...
          'Select .txt file to analyse', ...
          'MultiSelect', 'off');  
end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end

filename = file_list{:};

[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

% Select a random single channel data
channel_data = EEGdata(randi(length(chanlist),1),:);

% Plot the data
accs_plotEEGwaveform(channel_data,srate);

%% Compute Phase-amplitude coupling (Explore the combination)
freq4phase  = (6);
freq4power  = (14);
PACz    = nan(length(freq4phase),length(freq4power));
dPACz   = nan(length(freq4phase),length(freq4power));
PLVz    = nan(length(freq4phase),length(freq4power));
MIz     = nan(length(freq4phase),length(freq4power));
num_iter    = 200;
plot_option = 1;
for phase_no = 1:length(freq4phase)
    for power_no = 1:length(freq4power)
        result = accs_PAC_compute(channel_data,srate,freq4phase(phase_no),freq4power(power_no),num_iter,plot_option);
        PACz(phase_no,power_no)    = result.PACz;
        dPACz(phase_no,power_no)   = result.dPACz;
        PLVz(phase_no,power_no)    = result.PLVz;
        MIz(phase_no,power_no)     = result.MIz;
    end
end