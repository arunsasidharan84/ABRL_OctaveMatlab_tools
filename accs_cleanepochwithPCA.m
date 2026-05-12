function [clean_epoch] = accs_cleanepochwithPCA(org_epoch,cleanmethod,parameters)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_cleanepochwithPCA
%   -   To clean single epochs for eye blinks and other large amplitude 
%       artefacts using PCA followed by removal of high amplitude part of
%       the dominant PC and reconstructing the epoch
%   PC cleaning could be done using EMD or smoothing filter
% 
% Usage: clean_epoch = accs_cleanepochwithPCA(org_epoch)
%        clean_epoch = accs_cleanepochwithPCA(org_epoch,'smooth')
%        clean_epoch = accs_cleanepochwithPCA(org_epoch,'smooth',parameters)
% 
% Inputs:
%       org_epoch   = [nchan x nsamples]
%		cleanmethod = 'smooth' or 'emd'
%       parameters  = structure with threshold parameters
%           pc_threshold = residual variance threshold to find noisy PC
%               (Default: 60)
%           smooth_span  = smooth filter span in points 
%           emd_sd  = robust SD threshold to identify noisy EMD of the PC 
%               (Default: 3)
%           emd_max = max value threshold to identify noisy EMD of the PC 
%               (Default: 50)
% 
% Outputs:
%       clean_epoch = [nchan x nsamples]
%
% DISCLAIMER: Requires accs_PCA,smooth,emd 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jan 2023; Arun Sasidharan, CCS, NIMHANS
% Copyright (C) 2023 CCS, NIMHANS, Bengaluru, India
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

if ~exist('cleanmethod','var')
	cleanmethod = 'smooth';
end
if ~exist('parameters','var')
	parameters.pc_threshold = 60;
    parameters.smooth_span  = size(org_epoch,2)/2;
    parameters.emd_sd       = 3;
    parameters.emd_max      = 50;
end

[pc,pc_wt,pc_residualvar] = accs_PCA(org_epoch);

artefact_pcindx = find(pc_residualvar >= parameters.pc_threshold);
cleaned_pc = pc;    
for artefact_pc_no = 1:length(artefact_pcindx)        
    artefact_pc = sum(pc(artefact_pcindx(artefact_pc_no),:),1);
    switch cleanmethod
        case 'smooth'
            % Use smoothing
            try
                nonartefact_pc = artefact_pc - smooth(artefact_pc,floor(parameters.smooth_span))';
            catch
                nonartefact_pc = artefact_pc - smoothdata(artefact_pc,"movmean",floor(parameters.smooth_span));
            end
    
        case 'emd'
            % Use EMD
            imfs = emd(artefact_pc);
            imfs = imfs';
            nonartefact_imfs    = ...
                1.4826 * mad(imfs,1,2) > parameters.emd_sd &...
                max(abs(imfs),[],2)>parameters.emd_max;
            nonartefact_pc      = sum(imfs(~nonartefact_imfs,:),1);

    end
    cleaned_pc(artefact_pcindx(artefact_pc_no),:) = nonartefact_pc;
end
clean_epoch = pc_wt*cleaned_pc;

end