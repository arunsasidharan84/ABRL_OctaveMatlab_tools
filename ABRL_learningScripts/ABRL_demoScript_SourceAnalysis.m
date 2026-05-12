%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_demoScript_SourceAnalysis
%   -   Script that demontrates source analysis from BESS exported data
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 1 May 2019; Arun Sasidharan, ABRL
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

%% Select ASCII (text file) exported from BESS Waveform viewer and load data
[filename, rootDir, ~] = uigetfile({'*.txt'}, ...
      'Select .txt file exported from BESS Waveform viewer', ...
      'MultiSelect', 'off'); 
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

%% Plot the channel-level waveform
accs_plotEEGwaveform(EEGdata,srate,chanlist,100);

%% Get channel location information (EEGLAB format)
[chanlocs,chan_absent] = accs_generateChanlocs(chanlist);
EEGdata(chan_absent,:) = [];
chanlist(chan_absent)  = [];

%% Forward Model - 3 Shell sphere
%load('head_3ShellSphereModel_9mm.mat');
load('head_3ShellSphereModel_15002V.mat');
gainMatrix = accs_generateForwardSphericalHeadModel(chanlist,sphereModel);
gainMatrix = accs_generateForwardSphericalHeadModel(chanlist,sphereModel,'GSN_HydroCel_128_E1');

%% Inverse Model - sLORETA
leadFieldMatrix = accs_sLORETA(gainMatrix);
source_data     = leadFieldMatrix * EEGdata;

%% Compute Principle Component Analysis on source data and plot the main components
[pc,pc_wt,pc_residualvar] = accs_PCA(source_data);
accs_plotEEGwaveform(pc(pc_residualvar>1,:),srate);

%% Extract ROI data
[roi_data,roi_names] = accs_extractROIdata(source_data,sphereModel,'pca');

%% Plot the source-level waveform
accs_plotEEGwaveform(roi_data,srate,roi_names);

%% Plot the 3D source
frame_no = 1;
for timepoint = 1:srate/20:2000
    Source_timepoint = mean(reshape(source_data(:,timepoint),size(sphereModel.dipoles,2),size(sphereModel.dipoles,1)),1);
    val_lim = max(abs(Source_timepoint));
    sourcefig = figure;
    subplot(131);scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),[],Source_timepoint,'fill','s');
    view(0,90);caxis([-val_lim,val_lim]);colorbar;axis off;title('TOP');
    subplot(132);scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),[],Source_timepoint,'fill','s');
    view(0,0);caxis([-val_lim,val_lim]);colorbar;axis off;title('LEFT SIDE');
    subplot(133);scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),[],Source_timepoint,'fill','s');
    view(90,0);caxis([-val_lim,val_lim]);colorbar;axis off;title('FRONT');
    
    set(sourcefig, 'units','normalized',...
                    'outerposition',[0 0 1 0.35]);  
    figFrame(frame_no) = getframe(sourcefig);
    close(sourcefig);
    
    frame_no = frame_no + 1;
end
movie2avi(figFrame,'Source_movie3.avi','compression', 'None','fps',5);