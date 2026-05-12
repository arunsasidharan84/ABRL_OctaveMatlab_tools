function [event,angelinfo,EPrime] = accs_createEventEMOANGEL(event,srate,eprimeheader,...
    eprimedata,eprimetext,level_no,useeegtime,version_no)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_createEventEMOANGEL
%       - To create event structure based on EPrime .txt file for EMOANGEL
% 
% Usage: [event,angelinfo] = accs_createEventEMOANGEL(event,srate,eprimeheader,eprimedata,eprimetext,level_no)
% 
% Inputs:
%		event        = original event structure in EEGLAB format
%       srate        = sampling rate 
%       eprimeheader = header info from eprime .txt file (using read_eprimetxt.m function)
%		eprimedata   = marker info from eprime .txt file (using read_eprimetxt.m function)
%       eprimetext   = label info from eprime .txt file (using read_eprimetxt.m function)
%       level_no     = EMOANGEL level
%       useeegtime   = 0: Use Eprime latencies
%                      1: Use EEG marker latencies
%       version_no   = [Default: 1]
% 
% Outputs:
%		event       = updated event structure in EEGLAB format 
%       angelinfo   = structure with additiona info
%                       epochlimits
%                       epochbaseline
%                       visualmarkerdelay
%                       auditorymarkerdelay
%                       unfoldorder
%       EPrime      = structure with marker details 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Oct 2021; Arun Sasidharan, CCS
% 
% Copyright (C) 2021 CCS, NIMHANS, Bengaluru, India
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

if ~exist('useeegtime','var')
    useeegtime       = 1;
end

if ~exist('version_no','var')
    version_no       = 1;
end

% function [matchindx] = matchlists(list1,list2)    
%     i = 1;
%     j = 1;
%     matchindx = false(length(list1),1);
%     while j <= length(list1) && i <= length(list2)
%         if contains(list1(j),list2(i))
%             matchindx(j) = true;
%             i = i + 1;
%             j = j + 1;
%         else
%             j = j + 1;
%         end
%     end
%     matchindx = find(matchindx);
% end

function [matchindx] = matchlists(list1,list2)    
    matchindx = cell(1,length(list2));
    for i = 1:length(list2)
        matchindx{i} = find(ismember(list1,list2(i)));
    end
    matchindx = unique(cell2mat(matchindx(:)));
end


%% Get the marker details to a structure
EEGmarkers = strrep(strrep({event(:).type}','S',''),' ','');
EPrime = struct();
switch level_no
    case 1          
        if mod(abs(sum([event(:).latency])),1) == 0
            EEGlatencies = [event(:).latency]';% If latency is in points
        else
            EEGlatencies = round(([event(:).latency]'/srate)*1000);% If latency is in ms
        end

        EPrime.visstimlabels    = eprimetext(:,strcmp(eprimeheader,'stimcondition'));
        EPrime.visstimmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'stimmarker'))'))';
        EPrime.visstimlatency   = eprimedata(:,strcmp(eprimeheader,'StimProbe.OnsetTime'));
        % Get EPrime marker lag from EEG markers        
        evtindx2match = find(strcmp(EPrime.visstimmarkers(1),EEGmarkers),1);
        EEG2Eprime_lag = EEGlatencies(evtindx2match) - EPrime.visstimlatency(1);% in ms
        if useeegtime == 0
            EPrime.visstimlatency = EPrime.visstimlatency + EEG2Eprime_lag;
        else
            matchindx = matchlists(EEGmarkers,EPrime.visstimmarkers);
            EPrime.visstimlatency   = EEGlatencies(matchindx);
        end             

        EPrime.visdistlabels    = eprimetext(:,strcmp(eprimeheader,'visualdistcondition'));
        EPrime.visdistmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'visualdistmarker'))'))';
        if useeegtime == 0
            EPrime.visdistlatency   = eprimedata(:,strcmp(eprimeheader,'StimProbe.OnsetTime'));
            EPrime.visdistlatency   = EPrime.visdistlatency + EEG2Eprime_lag;
        else
            matchindx = matchlists(EEGmarkers,EPrime.visdistmarkers);
            EPrime.visdistlatency   = EEGlatencies(matchindx);
        end

        EPrime.auddistlabels    = eprimetext(:,strcmp(eprimeheader,'sounddistfile'));
        EPrime.auddistmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'sounddistmarker'))'))';
        if useeegtime == 0
            EPrime.auddistlatency   = eprimedata(:,strcmp(eprimeheader,'PreStim2.OnsetTime'));
            EPrime.auddistlatency   = EPrime.auddistlatency + EEG2Eprime_lag;
        else
            matchindx = matchlists(EEGmarkers,EPrime.auddistmarkers);
            EPrime.auddistlatency   = EEGlatencies(matchindx);
        end

        EPrime.audfdbklabels    = eprimetext(:,strcmp(eprimeheader,'corollarycondition'));
        EPrime.audfdbkmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'corollarymarker'))'))';
        if useeegtime == 0
            EPrime.audfdbklatency   = eprimedata(:,strcmp(eprimeheader,'PreStim2.OnsetTime'));
            EPrime.audfdbklatency   = EPrime.audfdbklatency + EEG2Eprime_lag;
        else
            matchindx = matchlists(EEGmarkers,EPrime.audfdbkmarkers);
            EPrime.audfdbklatency   = EEGlatencies(matchindx);
        end
        
        EPrime.keyresplabels    = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimProbe.RESP'))'))';            
        EPrime.keyresplabels    = strrep(strrep(EPrime.keyresplabels,'1','leftpress'),'5','rightpress');
        EPrime.keyrespmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimProbe.RESP'))'))';  
        EPrime.keyresptime      = eprimedata(:,strcmp(eprimeheader,'StimProbe.RT'));
        if useeegtime == 0
            EPrime.keyresplatency   = eprimedata(:,strcmp(eprimeheader,'StimProbe.RTTime'));
            EPrime.keyresplatency   = EPrime.keyresplatency + EEG2Eprime_lag;
        else
            EPrime.keyresplatency   = EPrime.visdistlatency + EPrime.keyresptime;
        end
        

        EPrime.accuracylabels    = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimProbe.ACC'))'))';
        mask_accuracy            = cellfun(@(y) isempty(regexpi(y,'baseline')),EPrime.visstimlabels);
        EPrime.accuracylabels(mask_accuracy) = strrep(strrep(EPrime.accuracylabels(mask_accuracy),'1','correct'),'0','wrong');
        EPrime.accuracymarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimProbe.ACC'))'))';
        EPrime.accuracylatency   = EPrime.keyresplatency;

       
        angelinfo.visualmarkerdelay = 0;% For Visual stimuli
        angelinfo.auditorymarkerdelay = 0;% For Auditorystimuli
        if version_no == 0
            angelinfo.visualmarkerdelay = 500;% For Visual stimuli
            angelinfo.auditorymarkerdelay = 500;% For Auditorystimuli
        end

        angelinfo.epochlimits         = [-0.5,1.0];
        angelinfo.epochbaseline       = [-0.1,0];    
        angelinfo.markerdetails = {...
            {'top','bottom'},{'top','bottom'},EPrime.visdistlatency,EPrime.visdistlabels,{'O1'},[-100,700],[0,700];...
            {'Freq','Rare'},{'FreqFace','RareFace'},EPrime.visstimlatency,EPrime.visstimlabels,{'Pz'},[-200,800],[0,800];...
            {'LeftFace','RightFace'},{'LeftFace','RightFace'},EPrime.visstimlatency,EPrime.visstimlabels,{'O1'},[-200,700],[0,700];...
            {'FacePresent','FaceAbsent'},{'FacePresent','FaceAbsent'},EPrime.visstimlatency,EPrime.visstimlabels,{'O1'},[-100,700],[0,700];...
            {'std','S2std'},{'S1std','S2std'},EPrime.auddistlatency,EPrime.auddistlabels,{'Cz'},[-100,500],[0,500];...
            {'std','deviant'},{'S1std','S1dev'},EPrime.auddistlatency,EPrime.auddistlabels,{'Cz'},[-100,500],[0,500];...
            {'cdon','cdoff','nocd'},{'cdon','cdoff','nocd'},EPrime.audfdbklatency,EPrime.audfdbklabels,{'Fz'},[-100,500],[0,500];...
            {'leftpress','rightpress'},{'leftpress','rightpress'},EPrime.keyresplatency,EPrime.keyresplabels,{'F3'},[-500,700],[-500,100];...
            {'correct','wrong'},{'correct','wrong'},EPrime.accuracylatency,EPrime.accuracylabels,{'Fz'},[-300,500],[-100,500];...
            };            
        angelinfo.unfoldorder = {1:size(angelinfo.markerdetails,1)};            
    case 2
        if mod(abs(sum([event(:).latency])),1) == 0
            EEGlatencies = [event(:).latency]';% If latency is in points
        else
            EEGlatencies = round(([event(:).latency]'/srate)*1000);% If latency is in ms
        end        

        mask_passive = cellfun(@(y) ~isempty(regexpi(y,'Passive')),eprimetext(:,strcmp(eprimeheader,'Running[Trial]')));
        mask_active  = cellfun(@(y) isempty(regexpi(y,'Passive')),eprimetext(:,strcmp(eprimeheader,'Running[Trial]')));
        EPrime.emostimlabels    = eprimetext(:,strcmp(eprimeheader,'folder'));
        EPrime.emostimfiles     = eprimetext(:,strcmp(eprimeheader,'filename'));
        if isempty(EPrime.emostimlabels) % New format
            EPrime.emostimlabels    = eprimetext(:,strcmp(eprimeheader,'stimcondition'));
        end
        mask_std   = cellfun(@(y) ~isempty(regexpi(y,'Standard')),EPrime.emostimlabels);
        mask_nostd = cellfun(@(y) isempty(regexpi(y,'Standard')),EPrime.emostimlabels);
        EPrime.emostimlabels(mask_passive) = cellfun(@(x) ['passive-',x],EPrime.emostimlabels(mask_passive),'UniformOutput',false);
        EPrime.emostimlabels(mask_active)  = cellfun(@(x) ['active-',x],EPrime.emostimlabels(mask_active),'UniformOutput',false);
        %EPrime.emostimlabels(mask_std & mask_passive)  = cellfun(@(x) [x,'_Rare'],EPrime.emostimlabels(mask_std & mask_passive),'UniformOutput',false);
        EPrime.emostimlabels(mask_nostd & mask_active) = cellfun(@(x) [x,'-Rare'],EPrime.emostimlabels(mask_nostd & mask_active),'UniformOutput',false);
        EPrime.emostimlabels(mask_std & mask_active)  = cellfun(@(x) [x,'-Freq'],EPrime.emostimlabels(mask_std & mask_active),'UniformOutput',false);
        %EPrime.emostimlabels(mask_nostd & mask_passive) = cellfun(@(x) [x,'_Freq'],EPrime.emostimlabels(mask_nostd & mask_passive),'UniformOutput',false);            
        EPrime.emostimmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'stimmarker'))'))';
        EPrime.emostimlatency   = zeros(size(eprimedata,1),1);
        EPrime.emostimlatency(mask_passive)   = eprimedata(mask_passive,strcmp(eprimeheader,'StimulusPassive.OnsetTime'));
        EPrime.emostimlatency(mask_active)    = eprimedata(mask_active,strcmp(eprimeheader,'StimulusActive.OnsetTime'));
        % Get EPrime marker lag from EEG markers        
        evtindx2match = find(strcmp(EPrime.emostimmarkers(1),EEGmarkers),1);
        if isempty(evtindx2match)
            evtindx2match = 1;
        end
        EEG2Eprime_lag = EEGlatencies(evtindx2match) - EPrime.emostimlatency(1);% in ms                            
        if useeegtime == 0            
            EPrime.emostimlatency   = EPrime.emostimlatency + EEG2Eprime_lag;
        else
            EPrime.emostimlatency                 = zeros(size(eprimedata,1),1);
            EPrime.emostimlatency(mask_passive)   = EEGlatencies(matchlists(EEGmarkers,EPrime.emostimmarkers(mask_passive)));
            EPrime.emostimlatency(mask_active)    = EEGlatencies(matchlists(EEGmarkers,EPrime.emostimmarkers(mask_active)));
        end

        EPrime.keyresplabels    = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.RESP'))'))';
        EPrime.keyresplabels    = strrep(strrep(EPrime.keyresplabels,'1','leftpress'),'5','rightpress');
        EPrime.keyrespmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.RESP'))'))';
        EPrime.keyresptime      = eprimedata(:,strcmp(eprimeheader,'StimulusActive.RT'));
        if useeegtime == 0
            EPrime.keyresplatency   = eprimedata(:,strcmp(eprimeheader,'StimulusActive.RTTime'));
            EPrime.keyresplatency   = EPrime.keyresplatency + EEG2Eprime_lag;
        else
            EPrime.keyresplatency   = EPrime.emostimlatency + EPrime.keyresptime;
        end

        EPrime.accuracylabels   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.ACC'))'))';
        EPrime.accuracylabels   = strrep(strrep(EPrime.accuracylabels,'1','correct'),'0','wrong');
        EPrime.accuracymarkers  = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.ACC'))'))';
        EPrime.accuracylatency   = EPrime.keyresplatency;

        EPrime.auddistlabels    = eprimetext(:,strcmp(eprimeheader,'toneFilename'));
        EPrime.auddistlabels    = strrep(EPrime.auddistlabels,'.wav','');
        EPrime.auddistmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'tonemarker'))'))';
        EPrime.auddistlatency   = eprimedata(:,strcmp(eprimeheader,'CheeseVariableTwo.OnsetTime'));
        if useeegtime == 0
            EPrime.auddistlatency   = eprimedata(:,strcmp(eprimeheader,'CheeseVariableTwo.OnsetTime'));
            EPrime.auddistlatency   = EPrime.auddistlatency + EEG2Eprime_lag;
        else
            EPrime.auddistlatency   = EEGlatencies(matchlists(EEGmarkers,EPrime.auddistmarkers));
        end        

        angelinfo.visualmarkerdelay = 0;% For Visual stimuli
        angelinfo.auditorymarkerdelay = 0;% For Auditorystimuli
        angelinfo.epochlimits         = [-0.5,1.5];
        angelinfo.epochbaseline       = [-0.1,0]; 
        angelinfo.markerdetails = {...
            {'active-Positive','active-Negative','active-Standard','passive-Neutral'},...
                {'Positive','Negative','Standard','Neutral'},...
                EPrime.emostimlatency,EPrime.emostimlabels,{'Pz'},[-200,1500],[0,1500],EPrime.emostimfiles;...
            {'Freq','Rare'},{'FreqEmotion','RareEmotion'},EPrime.emostimlatency,EPrime.emostimlabels,{'Pz'},[-200,800],[0,800],EPrime.emostimfiles;...               
            {'std','S2std'},{'S1std','S2std'},EPrime.auddistlatency,EPrime.auddistlabels,{'Cz'},[-100,500],[0,500],{};...
            {'std','deviant'},{'S1std','S1dev'},EPrime.auddistlatency,EPrime.auddistlabels,{'Cz'},[-100,500],[0,500],{};...
            {'leftpress','rightpress'},{'leftpress','rightpress'},EPrime.keyresplatency,EPrime.keyresplabels,{'F3'},[-500,700],[-500,100],{};...
            {'correct','wrong'},{'correct','wrong'},EPrime.accuracylatency,EPrime.accuracylabels,{'Fz'},[-300,500],[-100,500],{};...
            };     
        angelinfo.unfoldorder = {1:size(angelinfo.markerdetails,1)}; 
    case 3
        if mod(abs(sum([event(:).latency])),1) == 0
            EEGlatencies = [event(:).latency]';% If latency is in points
        else
            EEGlatencies = round(([event(:).latency]'/srate)*1000);% If latency is in ms
        end

        EPrime.emoconglabels    = eprimetext(:,strcmp(eprimeheader,'congruenceType'));
        mask_cong   = cellfun(@(y) ~isempty(regexpi(y,'Congruent')),eprimetext(:,strcmp(eprimeheader,'congruence')));
        mask_incong = cellfun(@(y) ~isempty(regexpi(y,'Incongruent')),eprimetext(:,strcmp(eprimeheader,'congruence')));
        EPrime.emoconglabels(mask_cong)     = cellfun(@(x) ['Congruent-',x],EPrime.emoconglabels(mask_cong),'UniformOutput',false);
        EPrime.emoconglabels(mask_incong)   = cellfun(@(x) ['Incongruent-',x],EPrime.emoconglabels(mask_incong),'UniformOutput',false);
        EPrime.emocongmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'activemarker'))'))';
        EPrime.emoconglatency   = eprimedata(:,strcmp(eprimeheader,'StimulusActive.OnsetTime'));
        % Get EPrime marker lag from EEG markers
        evtindx2match   = find(strcmp(EPrime.emocongmarkers(1),EEGmarkers),1);
        EEG2Eprime_lag  = EEGlatencies(evtindx2match) - EPrime.emoconglatency(1);% in ms

        if useeegtime == 0
            EPrime.emoconglatency   = EPrime.emoconglatency + EEG2Eprime_lag;
        else
            EPrime.emoconglatency   = EEGlatencies(matchlists(EEGmarkers,EPrime.emocongmarkers));
        end

        EPrime.keyresplabels    = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.RESP'))'))';
        EPrime.keyresplabels    = strrep(strrep(EPrime.keyresplabels,'1','leftpress'),'5','rightpress');
        EPrime.keyrespmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.RESP'))'))';
        EPrime.keyresptime      = eprimedata(:,strcmp(eprimeheader,'StimulusActive.RT'));
        if useeegtime == 0
            EPrime.keyresplatency   = eprimedata(:,strcmp(eprimeheader,'StimulusActive.RTTime'));
            EPrime.keyresplatency   = EPrime.keyresplatency + EEG2Eprime_lag;
        else
            EPrime.keyresplatency   = EPrime.emoconglatency + EPrime.keyresptime;
        end

        EPrime.accuracylabels   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.ACC'))'))';
        EPrime.accuracylabels   = strrep(strrep(EPrime.accuracylabels,'1','correct'),'0','wrong');
        EPrime.accuracymarkers  = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'StimulusActive.ACC'))'))';
        EPrime.accuracylatency   = EPrime.keyresplatency;

        EPrime.auddistlabels    = eprimetext(:,strcmp(eprimeheader,'toneFilename'));
        EPrime.auddistlabels    = strrep(EPrime.auddistlabels,'.wav','');
        EPrime.auddistmarkers   = strsplit(num2str(eprimedata(:,strcmp(eprimeheader,'tonemarker'))'))';
        if useeegtime == 0
            EPrime.auddistlatency   = eprimedata(:,strcmp(eprimeheader,'CheeseVariableTwo.OnsetTime'));
            EPrime.auddistlatency   = EPrime.auddistlatency + EEG2Eprime_lag;
        else
            EPrime.auddistlatency   = EEGlatencies(matchlists(EEGmarkers,EPrime.auddistmarkers));
        end
        
        angelinfo.visualmarkerdelay   = 400;% For Visual stimuli
        angelinfo.auditorymarkerdelay = 0;% For Auditorystimuli
        angelinfo.epochlimits         = [-0.5,1.5];
        angelinfo.epochbaseline       = [-0.1,0]; 
        angelinfo.markerdetails = {...
            {'pos-pos','neg-neg','pos-neg','neg-pos'},...
                {'pos-pos','neg-neg','pos-neg','neg-pos'},...
                EPrime.emoconglatency,EPrime.emoconglabels,{'Cz'},[-200,1500],[0,1500];...
            {'Congruent','Incongruent'},{'CongruentEmotion','IncongruentEmotion'},EPrime.emoconglatency,EPrime.emoconglabels,{'Cz'},[-200,1500],[0,1500];...               
            {'std','S2std'},{'S1std','S2std'},EPrime.auddistlatency,EPrime.auddistlabels,{'Cz'},[-100,500],[0,500];...
            {'std','deviant'},{'S1std','S1dev'},EPrime.auddistlatency,EPrime.auddistlabels,{'Cz'},[-100,500],[0,500];...
            {'leftpress','rightpress'},{'leftpress','rightpress'},EPrime.keyresplatency,EPrime.keyresplabels,{'F3'},[-500,700],[-500,100];...
            {'correct','wrong'},{'correct','wrong'},EPrime.accuracylatency,EPrime.accuracylabels,{'Fz'},[-300,500],[-100,500];...
            }; 
        angelinfo.unfoldorder = {1:size(angelinfo.markerdetails,1)}; 
end        

%% Convert marker codes to meaninglful string markers from EPrime data
event = [];
for markertype = 1:size(angelinfo.markerdetails,1)
    for event_no = 1:length(angelinfo.markerdetails{markertype,3})
        % Latency should not be zero and marker should not be empty
        if angelinfo.markerdetails{markertype,3}(event_no) ~= 0 && ~isempty(angelinfo.markerdetails{markertype,4}{event_no})
            for label_no = 1:length(angelinfo.markerdetails{markertype,1})

                % Continue only if the current event label is same as
                % original label from EPrime
                if ~isempty(regexpi(angelinfo.markerdetails{markertype,4}{event_no},...
                        angelinfo.markerdetails{markertype,1}{label_no}))
                    evt2edit = length(event)+ 1;
                    evtname = angelinfo.markerdetails{markertype,2}{label_no};
                    evtlatency = angelinfo.markerdetails{markertype,3}(event_no) + angelinfo.visualmarkerdelay; 

                    if size(angelinfo.markerdetails,2) > 7
                        if length(angelinfo.markerdetails{markertype,3}) == length(angelinfo.markerdetails{markertype,8})
                            evtfilename = angelinfo.markerdetails{markertype,8}{event_no};
                        else
                            evtfilename = '';
                        end
                    else
                        evtfilename = '';
                    end

                    % Corrections in case of old ANGEL
                    if strcmpi(angelinfo.markerdetails{markertype,4}{event_no},'std2')
                        evtlatency = evtlatency + 200;
                    elseif strcmpi(angelinfo.markerdetails{markertype,4}{event_no},'std3')
                        evtlatency = evtlatency + 400;
                    end

                    event(evt2edit).type        = evtname;
                    event(evt2edit).latency     = round((evtlatency*srate)/1000);% convert to samples
                    event(evt2edit).urevent     = evt2edit;
                    event(evt2edit).duration    = 1;    
                    event(evt2edit).filename    = evtfilename;

                    % Add marker for S2 in case of std sound distractor
                    if strcmpi(evtname,'S1std')
                        evt2edit = length(event)+ 1;
                        evtlatency = evtlatency + 500;
                        event(evt2edit).type        = 'S2std';
                        event(evt2edit).latency     = round((evtlatency*srate)/1000);% convert to samples
                        event(evt2edit).urevent     = evt2edit;
                        event(evt2edit).duration    = 1;
                    end
                end                                           
            end
        end
    end
end
% Reorder Events in terms of latency
[~,evtorder] = sort([event.latency]);
event = event(evtorder);
for event_no = 1:length(event)
    event(event_no).urevent = event_no;
end

%% Remove duplicate events
evt_merged = cellfun(@(x,y) sprintf('%i%i',x,y),...
    {event(:).type},{event(:).latency},'UniformOutput',false)';
[~,evt_nonduplicateindx]   = unique(evt_merged,'stable');
event = event(evt_nonduplicateindx);

end

