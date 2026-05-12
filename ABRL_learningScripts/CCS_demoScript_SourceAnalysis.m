%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% CCS_demoScript_SourceAnalysis
%   -   Script that demontrates source analysis
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 1 July 2020; Arun Sasidharan, CCS, NIMHANS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Select .mat file with microstate templates
[filename, rootDir, ~] = uigetfile({'*.mat'}, ...
      'Select .mat file with microstate templates', ...
      'MultiSelect', 'off'); 
cd(rootDir);

data = load(filename); %#ok<NASGU>
data = eval(['data.',filename(1:end-4)]);
maps = data(1).prototypes;
nmaps = size(maps,2);

load('chanloc_GSN_HydroCel_129.mat');
chanlist = {defaultChanLocs.labels}';

%% Forward Model - 3 Shell sphere
load('head_3ShellSphereModel_15002V.mat');
gainMatrix = accs_generateForwardSphericalHeadModel(chanlist,sphereModel,'GSN_HydroCel_128_E1');

%% Inverse Model - sLORETA
leadFieldMatrix = accs_sLORETA(gainMatrix);

for map_no = 1:nmaps
    %% Get microstate prototype
    EEGdata = double(maps(:,map_no));
    
    %% Extract Source data
    source_data     = leadFieldMatrix * EEGdata;

    %% Extract ROI data
    [roi_data,roi_names] = accs_extractROIdata(source_data,sphereModel);
    if map_no == 1
        map_data = zeros(length(roi_names),size(EEGdata,2));
        map_rois = cell(length(roi_names),size(EEGdata,2));
    end
    map_data(:,map_no) = roi_data;
    map_rois(:,map_no) = roi_names;
end

[~,indx] = sort(abs(map_data),1);
roi_maxlist = map_rois(indx);

[chanlocs,~] = accs_generateChanlocs(chanlist,'GSN_HydroCel_129');

figure;
set(gcf, 'units','normalized','outerposition',[0 0 0.6 1]);  
subplot_no = 1;
for map_no = 1:nmaps
    %% Get microstate prototype
    EEGdata = double(maps(:,map_no));
    source_data = leadFieldMatrix * EEGdata;
    source_data = mean(reshape(source_data,size(sphereModel.dipoles,2),size(sphereModel.dipoles,1)),1);
    val_lim = prctile(abs(source_data),90);
    
    subplot(nmaps,5,subplot_no);
    accs_plotheadmap(EEGdata,chanlocs);
    colorbar('off');
    title(sprintf('MAP-%i',map_no));
    subplot_no = subplot_no + 1;
        
    subplot(nmaps,5,subplot_no);
    scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),...
        [],source_data,'fill','s','MarkerFaceAlpha',.2,'MarkerEdgeAlpha',.2);
    view(0,90);caxis([-val_lim,val_lim]);colorbar;axis off;title(sprintf('TOP - MAP-%i',map_no));
    colorbar('off');
    subplot_no = subplot_no + 1;
    
    subplot(nmaps,5,subplot_no);
    scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),...
        [],source_data,'fill','s','MarkerFaceAlpha',.2,'MarkerEdgeAlpha',.2);
    view(0,0);caxis([-val_lim,val_lim]);colorbar;axis off;title(sprintf('LEFT SIDE - MAP-%i',map_no));
    colorbar('off');
    subplot_no = subplot_no + 1;
    
    subplot(nmaps,5,subplot_no);
    scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),...
        [],source_data,'fill','s','MarkerFaceAlpha',.2,'MarkerEdgeAlpha',.2);
    view(-90,0);caxis([-val_lim,val_lim]);colorbar;axis off;title(sprintf('BACK - MAP-%i',map_no));
    colorbar('off');
    subplot_no = subplot_no + 1;
    
    subplot(nmaps,5,subplot_no);
    title('Top 4 regions');
    text(0,0.90,roi_maxlist{end,map_no})
    text(0,0.70,roi_maxlist{end-1,map_no})
    text(0,0.50,roi_maxlist{end-2,map_no})
    text(0,0.30,roi_maxlist{end-3,map_no})
    axis('off')
    subplot_no = subplot_no + 1;
    
end

%% Plot the 3D source
frame_no = 1;
for map_no = 1:size(EEGdata,2)
    Source_timepoint = mean(reshape(source_data(:,map_no),size(sphereModel.dipoles,2),size(sphereModel.dipoles,1)),1);
    val_lim = max(abs(Source_timepoint));
    sourcefig = figure(map_no);
    subplot(131);scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),[],Source_timepoint,'fill','s');
    view(0,90);caxis([-val_lim,val_lim]);colorbar;axis off;title(sprintf('TOP - %i',map_no));
    subplot(132);scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),[],Source_timepoint,'fill','s');
    view(0,0);caxis([-val_lim,val_lim]);colorbar;axis off;title(sprintf('LEFT SIDE - %i',map_no));
    subplot(133);scatter3(sphereModel.dipoles(:,1),sphereModel.dipoles(:,2),sphereModel.dipoles(:,3),[],Source_timepoint,'fill','s');
    view(90,0);caxis([-val_lim,val_lim]);colorbar;axis off;title(sprintf('FRONT - %i',map_no));
    
    set(sourcefig, 'units','normalized',...
                    'outerposition',[0 0 1 0.35]);  
%     figFrame(frame_no) = getframe(sourcefig);
%     close(sourcefig);
    
%     frame_no = frame_no + 1;
end
movie2avi(figFrame,'Source_movie3.avi','compression', 'None','fps',5);