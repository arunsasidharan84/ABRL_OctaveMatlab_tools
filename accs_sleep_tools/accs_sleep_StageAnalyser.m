function [sleepData] = accs_sleep_StageAnalyser(sleepData,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_sleep_StageAnalyser
% 
% Centre for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Usage:   [sleepData] = accs_sleep_StageAnalyser(sleepData,output_option)
% 
% Purpose:  To analyze various sleep parameters from the sleep stage list 
%           - overall as well as cycle-wise.
% 
% Inputs:
%   sleepData         = [MATLAB Structure] containing stage list
%                       [Cell array] containing stage list
% 						NOTE: if input is a cell array then it will be placed into a structure
%   output_option     = 0 : no output as .mat file (default)
%                       1 : save output as .mat file
% 
% Outputs:
%   sleepData         = [MATLAB Structure] with results of Sleep analysis
%                       added
% 
% Dependent functions:
%   'accs_SplitVec', 'mintersect'
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 05 JUN 2013; Dr Arun Sasidharan, Nphy, NIMHANS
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
% Modified on: 08 June 2013; by Dr Arun Sasidharan; Minor bug fixes in
%   sleep stage analysis
% Modified on: 23 June 2013; by Dr Arun Sasidharan; Added sleep cycle 
%   analysis, variable names modified, data and result structure modified
% Modified on: 24 June 2013; by Dr Arun Sasidharan; Bug fix in sleep cycle 
%   analysis
% Modified on: 20 July 2013; by Dr Arun Sasidharan; Bug fix in sleep cycle 
%   analysis
% Modified on: 10 Jan 2014; by Dr Arun Sasidharan; Revision in
%   sleep-cycle-wise analysis
% Modified on: 21 Jan 2014; by Dr Arun Sasidharan; Bug fix to avoid
%   skipping analysis of files without all stage data.
% Modified on: 22 Jan 2014; by Dr Arun Sasidharan; Redesigned for use as 
%   function 
% Modified on: 30 Mar 2014; by Dr Arun Sasidharan; Revision in
%   sleep-cycle-wise analysis; Added provision for RK scored files
%   (i.e. added N4 stage)
% Modified on: 02 Sep 2014; by Dr Arun Sasidharan; Optimized the storing
%   of cycle-wise results using a loop
% Modified on: 12 Oct 2014; by Dr Arun Sasidharan; Revamped cycle-wise 
%  analysis logic; added stage shifts; modified WASO
% Modified on: 18 Oct 2014; by Dr Arun Sasidharan; Added option to avoid
%   creation of file output
% Modified on: 29 Jan 2015; by Dr Arun Sasidharan; Added option to get
%   sleep stage data directly from .edf scoring files
% Modified on: 19 Apr 2015; by Dr Arun Sasidharan; Corrected N3 and REM 
%	latency so as to be calculated from N2 onset; Added NREM and REM
%	transition parameter for each sleep cycle.
% Modified on: 27 Oct 2015; by Dr Arun Sasidharan; Added stage arousals and 
%   short awakenings. Corrected sleep onset to any stage deeper than N1.
%   Corrected total sleep time to include WASO and added actual sleep time
%   to include only sleep duration. Corrected percentage duration
%   calculations. Made stage transitions a per hour measurement so as to 
%   normalize for sleep duration differences. Bug fix for sleep cycle
%   calculation with respect to REM cycle duration, including adjacent REM blocks.
% Modified on: 03 Aug 2016; by Dr Arun Sasidharan; Made sure stage
%   transitions/stage arousals/awakenings are 0s even if REM periods  
%   are absent, so that these can be included in ANOVA design as the cycle 
%   was present.
% Modified on: 04 Aug 2016; by Dr Arun Sasidharan; Made changes to accept
%   filenames with extension.
% Modified on: 12 Dec 2016; by Dr Arun Sasidharan; Added 'try-catches' to
%   skip indexing issues for sleep cycles
% Modified on: 24 Jun 2018; by Dr Arun Sasidharan; Added provision to end
%   sleep cycle if NREM cycles are disrupted by shorter awakening
% Modified on: 25 Aug 2018; by Dr Arun Sasidharan; Handling indexing error 
%   in case of single sleep cycles 
% Modified on: 05 Oct 2018; by Dr Arun Sasidharan; Corrected N1 and N2 
%   latency to represent from start of recording
% Modified on: 29 Sep 2019; by Dr Arun Sasidharan; 
%   - Now directly reads from 'sleepData' structure
% Modified on: 17 Feb 2020; by Dr Arun Sasidharan; 
%   - Modifications to handle column to row vector conversion when called using 
% 	  oct2py
% Modified on: 29 Mar 2020; by Dr Arun Sasidharan; 
%   - Modified logic to find cycles separated by short awakening - removed the 
%	  requirement of short bouts of N3 stages between long NREM cycles
% Modified on: 11 Apr 2020; by Dr Arun Sasidharan; 
%   - Corrected REM cycle logic to allow any REM period duration after 
%	  verifying the original reference article; Added provision for first cycle 
%	  going into REM without long NREM period; Corrected cycle ending logic 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin >= 2
    output_option = varargin{1};
else
    output_option = 0;
end
if nargin >= 3
    cycle_option = varargin{2};
else
    cycle_option = 1;
end

% If the input is a cell array place it into a structure
if ~isstruct(sleepData) && iscell(sleepData)
	temp_list = sleepData;
	sleepData = struct();
	sleepData.sleepStage_list 	= temp_list;
	sleepData.subjectName 		= 'xxx';
end

% Make sure the indices are column vectors (Oct2Py can have issues)
if size(sleepData.sleepStage_list,2)>1
	sleepData.sleepStage_list = sleepData.sleepStage_list';
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%        
%% Analyze Sleep Stage Data in general
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

sleepData.sleepStage_list = strrep(sleepData.sleepStage_list,'N',''); % remove NREM prefix for consistency with old Polyman naming

% Get indices (or epoch numbers) of each sleep stage  
Wake_index =...
    find(strcmp(...
    sleepData.sleepStage_list,'W'));
N1_index =...
    find(strcmp(...
    sleepData.sleepStage_list,'1'));
N2_index =...
    find(strcmp(...
    sleepData.sleepStage_list,'2'));
N3_index =...
    find(strcmp(...
    sleepData.sleepStage_list,'3'));
N4_index =...
    find(strcmp(...
    sleepData.sleepStage_list,'4'));
REM_index =...
    find(strcmp(...
    sleepData.sleepStage_list,'R'));

% Make sure the indices are column vectors (Oct2Py can have issues)
if size(Wake_index,2)>1 || size(N1_index,2)>1 || size(N2_index,2)>1 || size(N3_index,2)>1 || size(N4_index,2)>1 || size(REM_index,2)>1
	Wake_index  = Wake_index';
	N1_index    = N1_index';
	N2_index    = N2_index';
	N3_index    = N3_index';
	N4_index    = N4_index';
	REM_index   = REM_index';
end

% Counting N3 and N4 together to take care of R&K scored files
N3_index = sort(vertcat(N3_index,N4_index)); %#ok<*AGROW>

if isempty(vertcat(N1_index,N2_index,N3_index,REM_index))
    error('No sleep epochs....terminating analysis.....')
end

SleepOnset = min(sort(vertcat(N2_index,N3_index,REM_index)));% First sleep epoch >N1 stage
Sleep_index = sort(vertcat(N1_index,N2_index,N3_index,REM_index));
Sleep_index(Sleep_index<SleepOnset) = [];% Remove indices before sleep onset
SleepOffset = min(Sleep_index(end)+1,length(sleepData.sleepStage_list)); % End of all sleep epochs

N2_N3_index = mintersect(vertcat(N2_index,N3_index),...
    [Sleep_index(1):Sleep_index(end)]');
NREM_index = mintersect(vertcat(N1_index,N2_index,N3_index),...
    [Sleep_index(1):Sleep_index(end)]');
WASO_index = Wake_index(Wake_index>SleepOnset);% Wake after sleep onset

% Analyze General sleep stage parameters
% NOTE: Duration is in mins i.e. (number of epochs)/2
TotalRecording_duration =...
    length(sleepData.sleepStage_list)/2;
Wake_duration =...
    length(Wake_index)/2;
N1_duration =...
    length(N1_index(N1_index>=SleepOnset))/2;
N2_duration =...
    length(N2_index(N2_index>=SleepOnset))/2;
N3_duration =...
    length(N3_index(N3_index>=SleepOnset))/2;
REM_duration =...
    length(REM_index(REM_index>=SleepOnset))/2;
TotalSleep_duration =...
    TotalRecording_duration - (SleepOnset/2);
ActualSleep_duration =...
    N1_duration + N2_duration + N3_duration + REM_duration;    
Wake_percentage =...
    100*(Wake_duration/TotalRecording_duration);
N1_percentage =...
    100*(N1_duration/ActualSleep_duration);
N2_percentage =...
    100*(N2_duration/ActualSleep_duration);
N3_percentage =...
    100*(N3_duration/ActualSleep_duration);
REM_percentage =...
    100*(REM_duration/ActualSleep_duration);
WASO_duration =...
        length(WASO_index)/2;

if ~isempty(N1_index)% Latency from start of recording
    N1_latency =...
        (min(N1_index))/2;
else
    N1_latency = NaN;
    N1_index = [0]; %#ok<*NBRAK>
end
if ~isempty(N2_index)% Latency from start of recording
    N2_latency =...
        (min(N2_index))/2;
else
    N2_latency = NaN;
    N2_index = [0];
end
if ~isempty(N3_index(N3_index>=SleepOnset))% Latency from sleep onset
    N3_latency =...
        (min(N3_index(N3_index>=SleepOnset))-SleepOnset)/2;
else
    N3_latency = NaN;
    N3_index = [0];
end
if ~isempty(REM_index(REM_index>=SleepOnset))% Latency from sleep onset
    REM_latency =...
        (min(REM_index(REM_index>=SleepOnset))-SleepOnset)/2;
else
    REM_latency = NaN;
    REM_index = [0];
end
SleepEfficiency_percentage =...
    100*(ActualSleep_duration/TotalRecording_duration);

% Transform stage list into numerical and character codes for pattern search
sleepStage_stringcodes = sleepData.sleepStage_list';
sleepStage_stringcodes = strrep(sleepStage_stringcodes,'W','0');
sleepStage_stringcodes = strrep(sleepStage_stringcodes,'R','5');
sleepStage_stringcodes = sleepStage_stringcodes(SleepOnset:SleepOffset);
sleepStage_numcodes = str2double(sleepStage_stringcodes);
sleepStage_stringcodes = [sleepStage_stringcodes{:}];% string codes need to be a character array

% Stage arousals are transitions from a deeper sleep stage to a lighter stage
% Ref:  Conte, F. et al., 2012. The effects of pre-sleep learning on 
%       sleep continuity, stability, and organization in elderly 
%       individuals. Frontiers in neurology, 3(July), p.109.
Stage_arousals_index = sort(...
    [regexp(sleepStage_stringcodes,'21'),...
    regexp(sleepStage_stringcodes,'32'),...
    regexp(sleepStage_stringcodes,'31'),...
    regexp(sleepStage_stringcodes,'51')]);
Stage_arousals = length(Stage_arousals_index);

% Compute sleep stage transitions
Stage_transitions_index = accs_SplitVec(sleepStage_numcodes,'equal','first');
Stage_transitions_index(1) = [];% First transition is irrelevant
Stage_transitions = length(Stage_transitions_index);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%        
%% Analyze Sleep Data cycle-wise
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Sleep cycles starts from the first N2 stage of a >= 15mins/30 epochs 
% of successive NREMS.
% Sleep cycle ends after a single REMS epoch in first cycle or 
% >= 5mins/10 epochs of REMS
% N1 stage within REMS cycle are considered part of it.
%   Ref: Aeschbach D, Borbély AA. All-night dynamics of the human sleep EEG. 
%   Journal of Sleep Research 1993; 2: 70–81.
% REM periods separated by <=15 mins are considered part of the 
%   same sleep cycle. No minumum duration criteria for REM period defined
%   Ref: Schulz, H, Dirlich, G, & Balteskonis, S (1980). The REM-NREM   
%   Sleep Cycle:Renewal Process or Periodically Driven Process?  
%   Sleep, 2(3), 319–328.
% Sleep cycle also ends after >= 5mins/10 epochs of Wake.
%   Ref: Armitage R, Hoffmann R, Fitch T, Trivedi M, & Rush AJ (2000). 
%   Temporal Characteristics of Delta Activity During NREM Sleep in 
%   Depressed Outpatients and Healthy Adults: Group and Sex Effects. 
%   Sleep, 23(5), 1–11.
% This part of code was inspired from 'sleepSMG toolbox' by 
%   Stephaing M Greer & Jared M Saletin, Sleep and Neuroimaging 
%   Laboratory (Matthew P Walker's Lab), University of California. 

% Initialize & Pre-allocate variables
SleepCycle_start = ...
    zeros(length(sleepData.sleepStage_list),1);
SleepCycle_end = ...
    zeros(length(sleepData.sleepStage_list),1);     

% NREM cycles are >= 15mins or 30 epochs of successive NREMS
[NREMcycle_starts,NREMcycle_ends,NREMcycle_duration] =...
    accs_SplitVec(NREM_index,'consecutive','firstval','lastval','length');
NREMcycle_starts 	= NREMcycle_starts(NREMcycle_duration>=30);
NREMcycle_ends 		= NREMcycle_ends(NREMcycle_duration>=30);

% REM periods separated by <=25 mins are part of same REM cycle
% i.e. any stages within REMS cycle could be considered part of it.
if REM_index ~= 0
    [REMcycle_starts,REMcycle_ends,REMcycle_duration] =...
        accs_SplitVec(REM_index,@(x) diff(x(:,1)-(1:length(x))')>50,...
        'firstval','lastval','length');
else
    REMcycle_starts = [];
    REMcycle_ends   = [];
end

REMcycle_duration = REMcycle_ends - REMcycle_starts + 1;
% REM cycles are >= 5mins or 10 epochs of REMS
%REMcycle_ends = REMcycle_ends(REMcycle_duration>=10);

% Rarely the first REM period may occur without a continous bout of NREM period
if ~isempty(REMcycle_ends) && ~isempty(NREMcycle_starts)
    if REMcycle_ends(1) < NREMcycle_starts(1)
	    NREMcycle_starts 	= [SleepOnset;NREMcycle_starts];
	    NREMcycle_ends 		= [REMcycle_starts(1);NREMcycle_ends];
    end
end

[Awakenings_index,Awakenings_duration] =...
    accs_SplitVec(Wake_index,'consecutive','firstval','length');

% Long Awakenings are >= 5mins or 10 epochs of Wake disrupting a sleep
% cycle
% Ref:  Armitage R, Hoffmann R, Fitch T, Trivedi M, & Rush AJ (2000). 
%       Temporal Characteristics of Delta Activity During NREM Sleep in 
%       Depressed Outpatients and Healthy Adults: Group and Sex Effects. 
%       Sleep, 23(5), 1–11.
LongAwakenings_index = Awakenings_index(Awakenings_duration>=10);
% Get the epoch before wake cycle so as to end sleep cycle
LongAwakenings_index = LongAwakenings_index-1;

% Short Awakenings are < 2mins or 4 epochs of Wake
% Ref:  Conte, F. et al., 2012. The effects of pre-sleep learning on 
%       sleep continuity, stability, and organization in elderly 
%       individuals. Frontiers in neurology, 3(July), p.109.
ShortAwakenings_index = Awakenings_index(Awakenings_duration<4);

numof_potentialcycles = length(NREMcycle_starts);
% Sleep cycle starts from Sleep onset
SleepCycle_start(1) = SleepOnset;
for iteration_no = 1:numof_potentialcycles
    if numof_potentialcycles>=1 
        % For first sleep cycle
        if max(SleepCycle_end)==0
            
            % If only one cycle, then make next cycle start as the end of
            % sleep to avoid indexing error
            if numof_potentialcycles == 1
                NREMcycle_starts(iteration_no+1) = Sleep_index(end);
            end
            
            % Find the end of sleep cycle
            try
                if iteration_no<numof_potentialcycles
					SleepCycle_endwindow = NREMcycle_ends(iteration_no):NREMcycle_starts(iteration_no+1);
				else	
					SleepCycle_endwindow = NREMcycle_ends(iteration_no):SleepOffset;
                end
				
				% Cycle stops at either the last REM or begining of long awakening
				if ~isempty(mintersect(SleepCycle_endwindow,REMcycle_ends'))
					SleepCycle_end(iteration_no) =...
						min(mintersect(SleepCycle_endwindow,REMcycle_ends'));
				elseif ~isempty(mintersect(SleepCycle_endwindow,LongAwakenings_index'))
					SleepCycle_end(iteration_no) =...
						min(mintersect(SleepCycle_endwindow,LongAwakenings_index'));
				end
				
            catch
                % if NREM cycles are >15mins apart, then a shorter wake
                % would have ended the sleep cycle. So go to the wake before 
                % which last N3 stage was seen (if any) and mark it as cycle end  
                if NREMcycle_starts(iteration_no+1)-NREMcycle_ends(iteration_no) >= 30 
					shortN3seg = [mintersect(...
                            NREMcycle_ends(iteration_no):NREMcycle_starts(iteration_no+1),...
                            N3_index')];
					if ~isempty(shortN3seg)
						SleepCycle_end(iteration_no) =...
							min([mintersect(...
								max(shortN3seg):NREMcycle_starts(iteration_no+1),...
								Wake_index')]);
					else
						SleepCycle_end(iteration_no) =...
							min([mintersect(...
								NREMcycle_ends(iteration_no):NREMcycle_starts(iteration_no+1),...
								Wake_index')]);
					end		
                end
            end

        % For subsequent sleep cycles
        elseif iteration_no<=numof_potentialcycles
            % If the last iteration found a sleep cycle end
            % Then set the start of next cycle as next N2/N3 epochs
            if SleepCycle_end(iteration_no-1) ~= 0
                try
                    SleepCycle_start(iteration_no) =...
                        min(N2_N3_index(N2_N3_index>SleepCycle_end(iteration_no-1)));
                catch
                end
            end
            
            % Find the end of sleep cycle
            try
                if iteration_no<numof_potentialcycles
					SleepCycle_endwindow = NREMcycle_ends(iteration_no):NREMcycle_starts(iteration_no+1);
				else	
					SleepCycle_endwindow = NREMcycle_ends(iteration_no):SleepOffset;
                end
				
				% Cycle stops at either the last REM or begining of long awakening
				if ~isempty(mintersect(SleepCycle_endwindow,REMcycle_ends'))
					SleepCycle_end(iteration_no) =...
						min(mintersect(SleepCycle_endwindow,REMcycle_ends'));
				elseif ~isempty(mintersect(SleepCycle_endwindow,LongAwakenings_index'))
					SleepCycle_end(iteration_no) =...
						min(mintersect(SleepCycle_endwindow,LongAwakenings_index'));
				end
            catch
            end     
        end    
    end
end

% Sleep cycle ends with the last sleep stage
SleepCycle_end(end) = Sleep_index(end);

% Remove zero values and duplicates
SleepCycle_start(SleepCycle_start == 0) = [];
SleepCycle_end(SleepCycle_end == 0) 	= [];
SleepCycle_start 	= unique(SleepCycle_start);
SleepCycle_end 		= unique(SleepCycle_end);

% Make sure Sleep cycle starts and ends are equal
if length(SleepCycle_start) == length(SleepCycle_end)+1
	SleepCycle_start(end) = [];
elseif length(SleepCycle_end) == length(SleepCycle_start)+1
	SleepCycle_start = [SleepCycle_start;min(N2_N3_index(N2_N3_index>SleepCycle_end(end-1)))];
end
if length(SleepCycle_start) ~= length(SleepCycle_end)
	ncycles = min(length(SleepCycle_start),length(SleepCycle_end));
    SleepCycle_start 	= SleepCycle_start(1:ncycles);
	SleepCycle_end 		= SleepCycle_end(1:ncycles);
end


% Pre-allocate
Wake_duration_cycle     = zeros(10,1);
N1_duration_cycle       = zeros(10,1);
N2_duration_cycle       = zeros(10,1);
N3_duration_cycle       = zeros(10,1);
REM_duration_cycle      = zeros(10,1);
SleepCycle_duration     = zeros(10,1);
Wake_percentage_cycle   = zeros(10,1);
N1_percentage_cycle     = zeros(10,1);
N2_percentage_cycle     = zeros(10,1);
N3_percentage_cycle     = zeros(10,1);
REM_percentage_cycle    = zeros(10,1);

%% Analyze Cycle-wise sleep stage parameters
for cycle_no = 1:length(SleepCycle_end)
    try
        if ~isempty(SleepCycle_start(cycle_no))
            SleepCycle_index{cycle_no} =...
                (SleepCycle_start(cycle_no)...
                :SleepCycle_end(cycle_no));
            Wake_duration_cycle(cycle_no) =...
                length(intersect(Wake_index,...
                SleepCycle_index{cycle_no}))/2;
            N1_duration_cycle(cycle_no) =...
                length(intersect(N1_index,...
                SleepCycle_index{cycle_no}))/2;
            N2_duration_cycle(cycle_no) =...
                length(intersect(N2_index,...
                SleepCycle_index{cycle_no}))/2;
            N3_duration_cycle(cycle_no) =...
                length(intersect(N3_index,...
                SleepCycle_index{cycle_no}))/2;
            NREM_duration_cycle(cycle_no) =...
                N1_duration_cycle(cycle_no)+...
                N2_duration_cycle(cycle_no)+...
                N3_duration_cycle(cycle_no);
            REM_duration_cycle(cycle_no) =...
                length(intersect(REM_index,...
                SleepCycle_index{cycle_no}))/2;
            SleepCycle_duration(cycle_no) =...
                length(SleepCycle_index{cycle_no})/2;

            Wake_percentage_cycle(cycle_no) =...
                100*(Wake_duration_cycle(cycle_no)...
                /SleepCycle_duration(cycle_no));
            N1_percentage_cycle(cycle_no) =...
                100*(N1_duration_cycle(cycle_no)...
                /SleepCycle_duration(cycle_no));
            N2_percentage_cycle(cycle_no) =...
                100*(N2_duration_cycle(cycle_no)...
                /SleepCycle_duration(cycle_no));
            N3_percentage_cycle(cycle_no) =...
                100*(N3_duration_cycle(cycle_no)...
                /SleepCycle_duration(cycle_no));
            REM_percentage_cycle(cycle_no) =...
                100*(REM_duration_cycle(cycle_no)...
                /SleepCycle_duration(cycle_no));

            % Find the indices of NREM & REM periods if REM epochs are present
            if REM_duration_cycle(cycle_no)~=0
                NREM_cycle_index{cycle_no} =...
                    (SleepCycle_start(cycle_no)...
                    :min(intersect(REM_index,...
                        SleepCycle_index{cycle_no}))-1);
                REM_cycle_index{cycle_no} =...
                    (NREM_cycle_index{cycle_no}(end)+1)...
                    :SleepCycle_end(cycle_no);
            % Find the indices of NREM & REM periods if REM epochs are absent
            else
                NREM_cycle_index{cycle_no} =...
                    (SleepCycle_start(cycle_no)...
                    :SleepCycle_end(cycle_no));
                REM_cycle_index{cycle_no} = [];
            end

            % Find stage-transitions & stage-arousals in NREM period
            if ~isempty(NREM_cycle_index{cycle_no})
                NREM_StageTransitions_cycle(cycle_no) =...
                    length(intersect(Stage_transitions_index,...
                        NREM_cycle_index{cycle_no}));
                NREM_StageArousals_cycle(cycle_no) =...
                    length(intersect(Stage_arousals_index,...
                        NREM_cycle_index{cycle_no}));
                NREM_ShortAwakenings_cycle(cycle_no) =...
                    length(intersect(ShortAwakenings_index,...
                        NREM_cycle_index{cycle_no}));
            else
                NREM_StageTransitions_cycle(cycle_no) = 0;
                NREM_StageArousals_cycle(cycle_no) = 0;
                NREM_ShortAwakenings_cycle(cycle_no) = 0;
            end

            % Find stage-transitions & stage-arousals in REM period
            if ~isempty(REM_cycle_index{cycle_no})
                REM_StageTransitions_cycle(cycle_no) =...
                    length(intersect(Stage_transitions_index,...
                        REM_cycle_index{cycle_no}));
                REM_StageArousals_cycle(cycle_no) =...
                    length(intersect(Stage_arousals_index,...
                        REM_cycle_index{cycle_no}));
                REM_ShortAwakenings_cycle(cycle_no) =...
                    length(intersect(ShortAwakenings_index,...
                        REM_cycle_index{cycle_no}));
            else
                REM_StageTransitions_cycle(cycle_no) = 0;
                REM_StageArousals_cycle(cycle_no) = 0;
                REM_ShortAwakenings_cycle(cycle_no) = 0;
            end            
        end
    catch
    end    
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%        
%% Store Sleep Stage Results to the Data structure
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Store general parameters
sleepData.wake_index = Wake_index;
sleepData.N1_index = N1_index;
sleepData.N2_index = N2_index;
sleepData.N3_index = N3_index;
sleepData.REM_index = REM_index;
sleepData.SleepCycle_start = SleepCycle_start;
sleepData.SleepCycle_end = SleepCycle_end;

% Store Fullnight sleep stage parameters
sleepData.fullnight.TotalRecording_duration =...
    TotalRecording_duration;
sleepData.fullnight.SleepOnsetLatency =...
    SleepOnset/2;
sleepData.fullnight.TotalSleep_duration =...
    TotalSleep_duration;
sleepData.fullnight.ActualSleep_duration =...
    ActualSleep_duration;
sleepData.fullnight.Wake_duration =...
    Wake_duration;
sleepData.fullnight.WASO_duration =...
    WASO_duration;
sleepData.fullnight.N1_duration =...
    N1_duration;
sleepData.fullnight.N2_duration =...
    N2_duration;
sleepData.fullnight.N3_duration =...
    N3_duration;
sleepData.fullnight.REM_duration =...
    REM_duration;
sleepData.fullnight.Wake_percentage =...
    Wake_percentage;
sleepData.fullnight.WASO_percentage =...
    100*(WASO_duration/TotalSleep_duration);
sleepData.fullnight.N1_percentage =...
    N1_percentage;
sleepData.fullnight.N2_percentage =...
    N2_percentage;
sleepData.fullnight.N3_percentage =...
    N3_percentage;
sleepData.fullnight.REM_percentage =...
    REM_percentage;
sleepData.fullnight.N1_latency =...
    N1_latency;
sleepData.fullnight.N2_latency =...
    N2_latency;
sleepData.fullnight.N3_latency =...
    N3_latency;
sleepData.fullnight.REM_latency =...
    REM_latency;
sleepData.fullnight.SleepEfficiency_percentage =...
    SleepEfficiency_percentage;
sleepData.fullnight.SleepCycle_number =...
    length(SleepCycle_end);
sleepData.fullnight.Stage_transitions =...
    60*(Stage_transitions/ActualSleep_duration);
sleepData.fullnight.ShortAwakenings =...
    60*(length(ShortAwakenings_index)/ActualSleep_duration);
sleepData.fullnight.Stage_arousals =...
    60*(Stage_arousals/...
    sum([N2_duration,N3_duration,REM_duration]));

% Store Cycle-wise sleep stage parameters
if cycle_option == 1
    for cycle_no = 1:length(SleepCycle_end)
        try
            sleepData.cycle(cycle_no).Sleep_duration_cycle =...
                SleepCycle_duration(cycle_no);
            sleepData.cycle(cycle_no).Wake_duration_cycle =...
                Wake_duration_cycle(cycle_no);
            sleepData.cycle(cycle_no).N1_duration_cycle =...
                N1_duration_cycle(cycle_no);
            sleepData.cycle(cycle_no).N2_duration_cycle =...
                N2_duration_cycle(cycle_no);
            sleepData.cycle(cycle_no).N3_duration_cycle =...
                N3_duration_cycle(cycle_no);
            sleepData.cycle(cycle_no).REM_duration_cycle =...
                REM_duration_cycle(cycle_no);
            sleepData.cycle(cycle_no).Wake_percentage_cycle =...
                Wake_percentage_cycle(cycle_no);
            sleepData.cycle(cycle_no).N1_percentage_cycle =...
                N1_percentage_cycle(cycle_no);
            sleepData.cycle(cycle_no).N2_percentage_cycle =...
                N2_percentage_cycle(cycle_no);
            sleepData.cycle(cycle_no).N3_percentage_cycle =...
                N3_percentage_cycle(cycle_no);
            sleepData.cycle(cycle_no).REM_percentage_cycle =...
                REM_percentage_cycle(cycle_no);
            if NREM_duration_cycle(cycle_no) ~= 0         
                sleepData.cycle(cycle_no).NREM_StageTransitions_cycle =...
                    60*(NREM_StageTransitions_cycle(cycle_no)/NREM_duration_cycle(cycle_no));
                sleepData.cycle(cycle_no).NREM_StageArousals_cycle =...
                    60*(NREM_StageArousals_cycle(cycle_no)/...
                    sum([N2_duration_cycle(cycle_no),N3_duration_cycle(cycle_no)]));
                sleepData.cycle(cycle_no).NREM_ShortAwakenings_cycle =...
                    60*(NREM_ShortAwakenings_cycle(cycle_no)/NREM_duration_cycle(cycle_no));
            else
                sleepData.cycle(cycle_no).NREM_StageTransitions_cycle = 0;
                sleepData.cycle(cycle_no).NREM_StageArousals_cycle = 0;
                sleepData.cycle(cycle_no).NREM_ShortAwakenings_cycle = 0;
            end
            if REM_duration_cycle(cycle_no) ~= 0
                sleepData.cycle(cycle_no).REM_StageTransitions_cycle =...
                    60*(REM_StageTransitions_cycle(cycle_no)/REM_duration_cycle(cycle_no)); 
                sleepData.cycle(cycle_no).REM_StageArousals_cycle =...
                    60*(REM_StageArousals_cycle(cycle_no)/REM_duration_cycle(cycle_no)); 
                sleepData.cycle(cycle_no).REM_ShortAwakenings_cycle =...
                    60*(REM_ShortAwakenings_cycle(cycle_no)/REM_duration_cycle(cycle_no)); 
            else
                sleepData.cycle(cycle_no).REM_StageTransitions_cycle = 0; 
                sleepData.cycle(cycle_no).REM_StageArousals_cycle = 0; 
                sleepData.cycle(cycle_no).REM_ShortAwakenings_cycle = 0; 
            end
        catch
        end
    end
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if output_option == 1
    % Save output as .mat file
    save_name_mat = [sleepData.subjectName,'_SleepStageResult.mat'];
    save(save_name_mat,'sleepData');
end

% Update the progress
fprintf('--------------------------------------------------------------\n');
fprintf('COMPLETED Sleep Stage Analysis for %s\n',sleepData.subjectName);
fprintf('--------------------------------------------------------------\n');

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
