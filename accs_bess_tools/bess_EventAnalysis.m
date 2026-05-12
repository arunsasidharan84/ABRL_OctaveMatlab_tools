function [analysis,datatable] = bess_EventAnalysis(filename,saveoption,stimindxlag)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_EventAnalysis
%   - To analyse performance from event annotations exported by BESS
% 
% Usage: datatable = bess_EventAnalysis(filename,saveoption,stimindxlag)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2022; Arun Sasidharan, CCS for ABRL
% 
% Copyright (C) 2022 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

%% Initialize variables.
if nargin<2
    saveoption = true;
end
if nargin<3
    stimindxlag = 1;
end

Annotation_data = bess_importEventAscii(filename);

%% Get the stimulus codes and names
annot = Annotation_data.type;
resp_indx = find(cellfun(@(x) ~isempty(regexpi(x,'#OnlineScore', 'once')),annot,'UniformOutput',true));
if sum(diff(resp_indx) == 1) > 0
    annot(resp_indx(diff(resp_indx) == 1)+1) = []; % Remove dulpicate response entries;
    resp_indx = find(cellfun(@(x) ~isempty(regexpi(x,'#OnlineScore', 'once')),annot,'UniformOutput',true));
end
annot_stim = annot(resp_indx-stimindxlag);
annot_resp = annot(resp_indx);

annot_resp = cellfun(@(x) strsplit(x,{' - ',' , '}),annot_resp,'UniformOutput',false);

%% Add into table
data = cell(length(annot_resp),4);
for marker_no = 1:length(annot_resp)
    data(marker_no,1) = annot_stim(marker_no);
    markerdata = annot_resp{marker_no}(2:2:end);
    data(marker_no,2:length(markerdata)+1) = markerdata;
end
datatable = cell2table(data,'VariableNames',{'Stim','ResponseAccuracy','ResponseTime','ResponseKey'});

%% Write to file
if saveoption
    writetable(datatable,sprintf('%s_performance.csv',filename(1:end-4)));
end

%% Analysis
n_correct = sum(ismember(datatable.ResponseAccuracy,'Correct Response'));
n_wrong   = sum(ismember(datatable.ResponseAccuracy,'Wrong Response'));
n_misses  = sum(ismember(datatable.ResponseAccuracy,'Keyboard Time out'));
n_total   = length(datatable.ResponseAccuracy);
analysis.p_correct = 100*(n_correct/n_total);
analysis.p_wrong   = 100*(n_wrong/n_total);
analysis.p_misses  = 100*(n_misses/n_total);