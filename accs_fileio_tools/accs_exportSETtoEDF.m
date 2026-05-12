function accs_exportSETtoEDF(set_file,edf_file) 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_exportSETtoEDF
%   -   To convert data from .set & .fdt files of EEGLAB to an EDF file
% 
% Inputs:
%		set_file   = filename of the .set file to be imported
% 					 OR EEG structure
%       edf_file   = filename of the .edf file to be created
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
% Modified on 09-07-2019 by Dr Arun Sasidharan;
% 	- also allows EEG structure as input
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if ischar(set_file)
	%% Import EEG data from .set and .fdt files
	EEG   = accs_loadSET(set_file);
elseif isstruct(set_file)
	EEG = set_file;
else
	error('Invalid input')
end

%% Generate header and data variables recquired for EDF generation
try
    header  = accs_createEDFheader(EEG.nbchan,EEG.srate,{EEG.chanlocs.labels}',{EEG.event.type}',[EEG.event.latency]'/EEG.srate);
catch
    header  = accs_createEDFheader(EEG.nbchan,EEG.srate,{EEG.chanlocs.labels}');
end
data    = accs_createEDFdata(EEG.data);

%% Create EDF file
accs_SaveEDF(edf_file, data, header);

