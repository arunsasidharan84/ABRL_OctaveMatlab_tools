function accs_sleep_NeuroloopgainGenerator(fileName,srate,chanlist,channel_selection)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_sleep_NeuroloopgainGenerator:
%
% Center for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Usage: accs_sleep_NeuroloopgainGenerator(fileName,channel_selection)
% 
% Purpose: To run Neuroloopgain analysis on PSG files (.edf) using the
%       'NeuroLoopGain.exe' file
%  
% Inputs:
%   fileName      		- file name or path to PSG EDF file
%	srate				- sampling rate of the PSG EDF file
%	chanlist 			- list of channels in the PSG EDF file [cell array]
%   channel_selection   - list of channels to analyse [cell array]
% 
% Outputs:
%   .edf files with neuroloop data (per channel & per oscillation)
% 
% Created by Dr Arun Sasidharan on 13 Sep 2014
% 
% Modified by Dr Arun Sasidharan on 29 Dec 2014; renamed the script & 
%   revamped the code
% Modified by Dr Arun Sasidharan on 26 Jul 2015; renamed the script & 
%   made provision to run on .set files
% Modified on: 05 Dec 2015; by Dr Arun Sasidharan; Redesigned for use as 
%   function 
% Modified on: 01 Aug 2016; by Dr Arun Sasidharan; Made provision to read 
%   from EEG structure as input
% Modified on: 04 Aug 2016; by Dr Arun Sasidharan; Added channel list as 
%   optional input, bug fix done for wait bar
% Modified on: 05 Aug 2016; by Dr Arun Sasidharan; Added file log, added
%   option to import of neuroloop file compilation into .mat file,
%   generalised neuroloop system command generation to allow oscillations
%   beyond spindle/delta.
% Modified on: 21 Aug 2016; by Dr Arun Sasidharan; Removed compilation step
% Modified on: 26 Oct 2016; by Dr Arun Sasidharan; Bug fix for file name 
% Modified on: 14 Apr 2020; by Dr Arun Sasidharan; 
%	Made changes to run as standalone function on EDF files 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

[inputDirectory,fileName] = fileparts(fileName);
if isempty(inputDirectory)
	inputDirectory 	= pwd;
end

% Neuroloop oscillations to analyse
neuroloop_types = ...
        {'delta',[1,1.5,0.01];...
        'spindle',[14,3.5,0.01]};

outputDirectory = [inputDirectory,'\neuroloop'];
mkdir(outputDirectory);
 

% Get the path with "NeuroLoopGain.exe"
function_path = fileparts(which('accs_sleep_NeuroloopgainGenerator.m'));

%% Loop for each file
file_waitbar = waitbar(0,'Please wait...','Name',...
    'Neuro Loop Gain Analysis');
set(file_waitbar,'Position', [465, 400, 270, 80])   

error1 = []; error2 = [];

tic

cd(inputDirectory);

% Get the channel list 
currentchannel_list = chanlist;
currentchannel_index = zeros(1,length(channel_selection));
for chan_no = 1:length(channel_selection)
	currentchannel_index(chan_no) =...
		find(strcmpi(currentchannel_list,channel_selection{chan_no}));
end

skipped_channels = [];
try
	for chan_no = 1:length(currentchannel_index)
		
		%% Run the "NeuroLoopGain.exe" on each channel
		% NOTE: The format is: 
		% "NeuroLoopGain.exe inputfilename channel-number outputfilename ...
		% frequency parameters (center-freq bandwidth fc smoothrate)
		% UNDERSAMPLE=samplingrate/50
		
		undersample = floor(srate/50);
		for type_no = 1:size(neuroloop_types,1)
			%% Neuroloop gain analysis
			system(sprintf([...                   
			   '%s\\NeuroLoopGain.exe %s\\%s ',...
			   '%i %s\\%s_%s_%s_NeuroLoopGain.edf ',...
			   '%f %f 1.8 %f /BATCH /OVERWRITE /UNDERSAMPLE=%i /',...
			   'LP:100 /HP:0 /xpibplus=9 /xpibminus=-9'],...
			   function_path,...
			   inputDirectory,...
			   [fileName,'.edf'],...
			   currentchannel_index(chan_no),...
			   outputDirectory,...
			   fileName,...             
			   currentchannel_list{currentchannel_index(chan_no)},...
			   neuroloop_types{type_no},...
			   neuroloop_types{type_no,2}(1),...
			   neuroloop_types{type_no,2}(2),...
			   neuroloop_types{type_no,2}(3),...
			   undersample));
		end                        
	   
		% Update file_waitbar after analysis of every subject file
		waitbar(((...
			chan_no/length(currentchannel_list))),...
			file_waitbar,...
			sprintf('Completed NeuroLoopGain Analysis of %s of file: %s\n',...
			currentchannel_list{currentchannel_index(chan_no)},fileName));
	end
	% Delete the .edf file
	% delete(fileName);
	
catch error2
	skipped_channels = [skipped_channels,chan_no]; %#ok<NASGU,AGROW>
	warning('Skipping the analysis of channel %s\n%s\n',...
		currentchannel_list{currentchannel_index(chan_no)},...
		error2.message)	
end    

if ~isempty(error1)
	fprintf(['\nSkipped Neuroloopgain analysis on %s ',...
		'as sleep .set file missing\n'],...
		fileName);
elseif ~isempty(error2)
	fprintf(['\nSkipped Neuroloopgain analysis on %s ',...
		'for %i channel(s)\n%s\n'],...
		fileName,length(skipped_channels),...
		error2.message);
else
	fprintf('\nCOMPLETED Neuroloopgain analysis on %s\n',...
		fileName);

	fprintf('--------------------------------------------------------------\n');    
	fprintf('COMPLETED Neuroloopgain analysis on %s\n',...
		fileName);
	fprintf('--------------------------------------------------------------\n');
end

close(file_waitbar)
close all
