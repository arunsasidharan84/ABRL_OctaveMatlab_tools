%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_sleep_NeuroloopAnalysisScript
%
% Centre for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Purpose:  To extract and analyse Neuroloop Gain of Spindle and Delta
%           using POLYMAN/BESS
%
% Dependencies: accs_ReadEDF.m,
%				accs_sleep_NeuroloopgainGenerator.m,
%				NeuroLoopGain.exe  
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 06 JUN 2020; Dr Arun Sasidharan, Nphy, NIMHANS
% 
% Copyright (C) 2020 CCS,NPHY, NIMHANS, Bengaluru, India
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

code_path = fileparts(mfilename('fullpath'));
addpath(code_path);

% Select .edf files
[file_list, rootDir, ~] = uigetfile({'*.edf'}, ...
	  'Select .edf file(s) for Neuroloop analysis', ...
	  'MultiSelect', 'on');  
if ischar(file_list) == 1
	file_list = {file_list};% Take care of single file selection
end

cd(rootDir)

% Open a result file
results_filename = sprintf('SleepNeuroloopAnalysisResults_%s.csv',datestr(now,'dd-mm-yyyy')); 
fID = fopen(results_filename,'w');
fprintf(fID,'File Name,Channel,Delta Neuroloop,Spindle Neuroloop\n');
fclose(fID);

for file_no = 1:length(file_list)
	
	[~, header] = accs_ReadEDF(file_list{file_no},0);
	srate 		= header.samplerate(1)/header.duration;
	chanlist 	= header.labels;
	
	if file_no == 1
		[index]   = listdlg('PromptString',...
			'Select the Channel to analyse:',...
			'SelectionMode','single','ListSize',[300,300],...
			'ListString',chanlist);
		neuroloopchan = chanlist(index);
	end
	
	accs_sleep_NeuroloopgainGenerator(...
		file_list{file_no},srate,chanlist,neuroloopchan);
	
	cd([rootDir,'neuroloop\'])
	deltaneuroloop_file   = sprintf('%s_%s_delta_NeuroLoopGain.edf',file_list{file_no}(1:end-4),neuroloopchan{:});
	spindleneuroloop_file = sprintf('%s_%s_spindle_NeuroLoopGain.edf',file_list{file_no}(1:end-4),neuroloopchan{:});
	
	[data, header]   	  = accs_ReadEDF(deltaneuroloop_file);
	deltaneuroloopgain    = data{12};
	[data, header]   	  = accs_ReadEDF(spindleneuroloop_file);
	spindleneuroloopgain  = data{12};
	
	avg_deltaneuroloopgain   = mean(prctile(deltaneuroloopgain,[75:100]));
	avg_spindleneuroloopgain = mean(prctile(spindleneuroloopgain,[75:100]));
	
	% Write to Result file
	cd(rootDir)
	fID = fopen(results_filename,'a');
	fprintf(fID,'%s,%s,%2.3f,%2.3f\n',...
		file_list{file_no},neuroloopchan{:},avg_deltaneuroloopgain,avg_spindleneuroloopgain);
	fclose(fID);
end