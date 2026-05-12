function [betas_all,condn_list_all,designMatrix] = accs_unfoldEMOANGEL(EEG,angelinfo)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_unfoldEMOANGEL
%       - To deconvolve EMOANGEL ERPs using UNFOLD functions
% 
% Usage: [betas_all,condn_list_all,designMatrix] = accs_unfoldEMOANGEL(EEG,angelinfo)
% 
% Inputs:
%		EEG         = structure in EEGLAB format
%       angelinfo   = structure with event info
%                       epochlimits
%                       epochbaseline
%                       visualmarkerdelay
%                       auditorymarkerdelay
%                       unfoldorder
% 
% Outputs:
%		betas_all       = beta values
%       condn_list_all  = list of conditions
%       designMatrix    = UNFOLD design matrix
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

eeglabpath = fileparts(which('eeglab'));
unfoldpath = dir(fullfile(eeglabpath,'plugins','unfold*'));
addpath(genpath(fullfile(unfoldpath(1).folder,unfoldpath(1).name)));

%% Analysis using UNFOLD
timelockevents  = {EEG.event.type}';
markerdetails   = angelinfo.markerdetails;
epochlimits     = angelinfo.epochlimits; 
unfoldorder     = angelinfo.unfoldorder;  


designMatrix        = [];
betas_all           = [];
condn_list_all      = {};
for order_no = 1:size(unfoldorder,2)
    % Define design matrix using UNFOLD
    cfgDesign = [];
    cfgDesign.eventtypes = [markerdetails{unfoldorder{order_no},2}];
    cfgDesign.eventtypes = cfgDesign.eventtypes(cellfun(@(x) any(strcmp(x,timelockevents)),cfgDesign.eventtypes));
    cfgDesign.eventtypes = unique(cfgDesign.eventtypes,'stable');
    cfgDesign.formula = repmat({'y~1'},size(cfgDesign.eventtypes));
    EEG = uf_designmat(EEG,cfgDesign);
    
    % Time-expand the design matrix using UNFOLD
    cfgTimeexpand = [];
    cfgTimeexpand.timelimits = epochlimits;
    EEG = uf_timeexpandDesignmat(EEG,cfgTimeexpand);        

    % Fit the deconvolution model using UNFOLD
    EEG = uf_glmfit(EEG,'method','lsmr'); % deconvolution    

    % Compile results using UNFOLD
    ufresult= uf_condense(EEG);
    %display(ufresult)

    betas_all           = cat(3,betas_all,ufresult.beta);
    condn_list_all      = cat(2,condn_list_all,cfgDesign.eventtypes);
    designMatrix        = cat(2,designMatrix,EEG.unfold.X);
end             

%% Remove duplicate design
[~,design_nonduplicateindx]   = unique(condn_list_all,'stable');
betas_all       = betas_all(:,:,design_nonduplicateindx);
condn_list_all  = condn_list_all(design_nonduplicateindx);
designMatrix    = designMatrix(:,design_nonduplicateindx);