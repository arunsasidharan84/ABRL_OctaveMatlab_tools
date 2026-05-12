%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_EpochrangeEEGreport
%   -   Script that can be called from BESS for EEG reporting from selected
%       epoch ranges
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2019; Arun Sasidharan, ABRL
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

%clc
%warning off
%more off

%inputvar = argv();
%% Get inputs
try
    inputvar = argv();% Get input parameters from commandline
catch error1
    inputvar = [];
end

if ~isempty(inputvar) && sum(strcmp(inputvar,'--force-gui')) == 0
  % set files to clean
  file_list = inputvar;
else
  % set files to clean
  [file_list, rootDir, ~] = uigetfile({'*.edf'}, ...
          'Select .edf file(s) to clean', ...
          'MultiSelect', 'on');  
end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end



%% Set analysis criteria
applyfilter 		= 1; % Whether to apply band-pass filter
applypreppipeline 	= 1; % Whether to apply ASR method
preppipeline_option = 3;
imf_ordermax        = 5;
EMD_std             = 0.5;
n_figcols           = 6;

% Set standard frequency bands
freq_bands = {...
    'Delta',1,4;...
    'Theta',4,8;...
    'Alpha',8,13;...
    'Beta',13,30;...
    'Gamma',30,80;...
    };

%% Load EEGLAB functions and filter function folder
eeglab('nogui')
eeglabpath              = which('eeglab'); 
eeglabpath              = fileparts(eeglabpath);
eeglabfilterfoldername  = dir([eeglabpath,'\plugins\firfilt*']);
if isfield(eeglabfilterfoldername,'folder')
	eeglabfilterfoldername = eeglabfilterfoldername.folder;
	addpath(eeglabfilterfoldername);
else
    eeglabfilterfoldername = eeglabfilterfoldername.name;
	addpath([eeglabpath,'\plugins\',eeglabfilterfoldername]);
end

for file_no = 1:length(file_list)    
	
	% Initiating progress bar
	file_waitbar = waitbar(0,'Starting...','Name',...
		'EEG Cleaning');
	set(file_waitbar,'Position', [465, 400, 270, 80]) 
	
	[fileDir,fileName,fileExt]  = fileparts(file_list{file_no});
	fileName                    = [fileName,fileExt]; %#ok<AGROW>
	if ~exist('rootDir','var')
		rootDir = fileDir;
	end
    
    try        	
        
        %% [1] Load the .edf file       
		waitbar(0/3,file_waitbar,'Loading EDF file');% Updating progress bar
		cd(rootDir)
        [EEG,data, header]  = accs_loadEDFtoEEG(fileName);
        subjname = regexp(header.patientID,' ','split');
        subjname = subjname{4};
        subjname = strrep(subjname,'_',' ');
        recdate = regexp(header.recordID,' ','split');
        recdate = recdate{2};
        rectime = strrep(header.starttime,'.',':');
		orig_chanlist       = {EEG.chanlocs.labels};
		nbchan              = length(orig_chanlist);
		
        %% [2] Filter the data
        if applyfilter == 1
            waitbar(1/3,file_waitbar,'Band-pass filtering');% Updating progress bar        
            EEG = pop_eegfiltnew(EEG,48,52,[], 1, [], 0);
            EEG = pop_eegfiltnew(EEG,.5,75,[], 0, [], 0);		
        end

        %% [3] Downsample the data
		waitbar(2/3,file_waitbar,'Downsampling');% Updating progress bar
        if EEG.srate/2 > 125
            EEG = pop_resample(EEG, floor(EEG.srate/2));
        end
        
        
        %% [4] Remove non EEG channels before analysis
		waitbar(3/3,file_waitbar,'Removing non-EEG channels');% Updating progress bar
        chanlist         = orig_chanlist;
        chan_nonEEG      = find(cellfun(@(x) numel(x),chanlist)<2);
        [~,chan_2remove] = intersect(chanlist,{'A1','A2'});         
        [~,chan_absent]  = accs_generateChanlocs(chanlist);% Add channel location
        EEG              = pop_select(EEG,'nochannel',unique([chan_absent,chan_2remove']));
        eeg_chanlist     = {EEG.chanlocs.labels};% update channel list
        eeg_chanloc      = EEG.chanlocs;
        
        %% [5] Automated EEG analysis
        
        epochrange_list = unique({EEG.event([EEG.event.duration] > 0).type});
        for epochrange_no = 1:length(epochrange_list)
            epochrange_indx = find(strcmp({EEG.event.type},epochrange_list(epochrange_no)));

            condn_freqmin   = zeros(length(epochrange_indx),imf_ordermax);
            condn_freqmax   = zeros(length(epochrange_indx),imf_ordermax);
            epochlength     = zeros(length(epochrange_indx),1);
            condn_freqname  = cell(1,imf_ordermax);
            
            condn_meanamp    = zeros(length(eeg_chanlist),imf_ordermax);
            condn_ampChange  = zeros(length(eeg_chanlist),imf_ordermax);
            condn_ampMap     = zeros(length(eeg_chanlist),imf_ordermax);
            condn_mapTransitions = zeros(1,imf_ordermax);
            
            condn_clustering = zeros(length(eeg_chanlist),imf_ordermax);
            condn_globalefficiency = zeros(length(eeg_chanlist),imf_ordermax);
            condn_goodchanindx     = true(length(eeg_chanlist),length(epochrange_indx));
            
            for epoch_no = 1:length(epochrange_indx)	
				waitbar(epoch_no/length(epochrange_indx),file_waitbar,sprintf('Analysing %s',epochrange_list{epochrange_no}));% Updating progress bar 
				
				epochstart = EEG.event(int16(epochrange_indx(epoch_no))).latency;
                epochend   = epochstart + (EEG.event(epochrange_indx(epoch_no)).duration);
                epochdata  = double(EEG.data(:,epochstart:epochend));
                
                % Make sure the epoch is small (<=5s) for effective EMD
                seg_length = min(5*EEG.srate,size(epochdata,2));
                startindx = randi(size(epochdata,2)-seg_length+1);
                epochdata = epochdata(:,(startindx:startindx+seg_length-1));
                epochlength(epoch_no) = size(epochdata,2);
                            

                if applypreppipeline == 1
                    % Run prep_pipeline and get parameters
                    noisyOut = accs_cleanEEG(epochdata,EEG.srate,eeg_chanlist,preppipeline_option); 

                    % Identify bad channels
                    badchan_indx = noisyOut.noisyChannels.all;
                    condn_goodchanindx(badchan_indx,epoch_no) = false;
                end
%                 epochdata(goodchan_indx,:) = [];
%                 eeg_chanlist(badchan_indx) = [];
%                 condn_meanamp(badchan_indx,:) = [];
%                 condn_ampChange(badchan_indx,:) = [];
%                 condn_ampMap(badchan_indx,:) = [];
%                 condn_clustering(badchan_indx,:) = [];
%                 condn_globalefficiency(badchan_indx,:) = [];
                
                % Re-reference to average reference
                epochdata = bsxfun(@minus,epochdata,trimmean(epochdata(condn_goodchanindx(:,epoch_no),:),20));
                
                
                [imfs,imf_residualvar,imf_freq,imf_env]  = accs_EMD(epochdata,imf_ordermax,EMD_std,[],EEG.srate);
                
                %% Plotting EMD %%% 
%                 figid = figure;
%                 chanindx = 2;
%                 set(figid, 'units','normalized','outerposition',[0.25 0.1 0.35 0.9]);
%                 for imf_no = 1:size(imfs,2)
%                     h1 = subplot(size(imfs,2)+1,1,1);
%                         plot(squeeze(sum(imfs(chanindx,[imf_no:size(imfs,2)],:),2)));
%                         if imf_no == 1
%                             maplim = get(gca,'YLim');
%                             pause(1)
%                         end
%                         ylim(maplim);
%                     h2 = subplot(size(imfs,2)+1,1,1+imf_no);
%                         plot(squeeze(imfs(chanindx,imf_no,:)));
%                         ylim(maplim); 
%                         title(sprintf('%2.1f-%2.1fHz',imf_freq(chanindx,imf_no,1),imf_freq(chanindx,imf_no,3)));
%                     pause(1)
%                     cla(h1)
%                 end
%                 h1 = subplot(size(imfs,2)+1,1,1);
%                     plot(squeeze(sum(imfs(chanindx,[1:size(imfs,2)],:),2)));
%                     ylim(maplim);
                %%%%%%%%%%%%%%%%%%%%%%%%%%
                wave_freqmin = min(imf_freq(:,:,2),[],1);
                wave_freqmax = max(imf_freq(:,:,2),[],1);
                
                % Remove IMFs with frequency undetermined (i.e. inf)
                imf_toremove = isinf(wave_freqmax + wave_freqmin);
                wave_freqmin(imf_toremove) = [];
                wave_freqmax(imf_toremove) = [];
                
                condn_freqmin(epoch_no,(1:length(wave_freqmin))) = wave_freqmin;
                condn_freqmax(epoch_no,(1:length(wave_freqmax))) = wave_freqmax;
                
                for freq_no = 1:length(wave_freqmin)
                                        
                    imf_indx = freq_no;
                    wave_gfp = squeeze(std(imf_env(:,imf_indx,:),1,1))';
                    wave_amp = squeeze(imf_env(:,imf_indx,:));                   
                    [ranked_amp,wave_rank_temp]    = sort(wave_amp,1,'descend');
                    wave_rank = zeros(size(wave_rank_temp));
                    for col_no = 1:size(ranked_amp,2)
                        rankties = accs_SplitVec(ranked_amp(:,col_no),'equal','bracket');
                        for ranktie_no = 1:size(rankties,1)
                            tieindx = wave_rank_temp((rankties(ranktie_no,1):rankties(ranktie_no,2)),col_no);
                            wave_rank(tieindx,col_no) = mean(rankties(ranktie_no,:));
                        end
                    end
                    [wave_gfp_peaks,wave_gfp_locs] = findpeaks(wave_gfp,...
                        'MINPEAKHEIGHT',median(wave_gfp),'MINPEAKDISTANCE',floor(0.1*EEG.srate));
                    
                    if epoch_no == 1 && freq_no == 1
                        condn_meanamp(:,freq_no)    = trimmean(wave_amp,20,2);
                        condn_ampChange(:,freq_no)  = 100*iqr(wave_amp,2)./condn_meanamp(:,freq_no);
                        condn_ampMap(:,freq_no)     = trimmean(wave_rank,20,2);
                        condn_mapTransitions(freq_no) = length(wave_gfp_locs)/(epochlength(epoch_no)/EEG.srate);
                    else
                        condn_meanamp(:,freq_no)    = (trimmean(wave_amp,20,2) + condn_meanamp(:,freq_no))/2;
                        condn_ampChange(:,freq_no)  = ((100*iqr(wave_amp,2)./condn_meanamp(:,freq_no)) + condn_ampChange(:,freq_no))/2;
                        condn_ampMap(:,freq_no)     = (trimmean(wave_rank,20,2) + condn_ampMap(:,freq_no))/2;
                        condn_mapTransitions(freq_no) = ((length(wave_gfp_locs)/(epochlength(epoch_no)/EEG.srate)) + condn_mapTransitions(freq_no))/2;
                    end
                        
                        
                      %% Plot IMF GFPs
%                     figid1 = figure;
%                     set(figid1, 'units','normalized','outerposition',[0.25 0.25 0.35 0.75]);
%                     for loc_no = 1:length(wave_gfp_locs)
%                         hold on;
%                         accs_plotEEGwaveform(wave_gfp,EEG.srate,'',[],figid1,'',wave_gfp_locs(loc_no));
%                         hold off;
%                     end
%                     figid2 = figure;
%                     set(figid2, 'units','normalized','outerposition',[0 0.05 1 0.25]);
%                     for loc_no = 1:length(wave_gfp_locs)
%                         subtightplot(1,length(wave_gfp_locs),loc_no,[0.01,0.04]);
%                         accs_plotheadmap(imf_env(:,imf_indx,wave_gfp_locs(loc_no)),eeg_chanlist);
%                     end
% 
%                     
                    %%%%%%%%%%%%%%%%%%%%%%%%%%

                    %% Coherence
                    chanpairs = nchoosek((1:size(imfs,1)),2);
                    amp_corr = zeros(size(chanpairs,1),1);

                    for chanpairs_no = 1:size(chanpairs,1)
                        eegdata1 = squeeze(imf_env(chanpairs(chanpairs_no,1),imf_indx,:))';    
                        eegdata2 = squeeze(imf_env(chanpairs(chanpairs_no,2),imf_indx,:))';      

                        % Calculate amplitude correlation
                        amp_corr(chanpairs_no) = corr(eegdata1',eegdata2');        
                    end

                    hi_corr_indx = abs(amp_corr) > 0.65;
                    
                    % Store into into a common structure
                    if epoch_no == 1 && freq_no == 1
                        condn_conn.chanPairs = chanpairs;
                        condn_conn.connectStrength = zeros(length(amp_corr),imf_ordermax);
                        condn_conn.connectStrength(:,freq_no) = amp_corr;
                    else
                        condn_conn.connectStrength(:,freq_no) = (amp_corr + condn_conn.connectStrength(:,freq_no))/2;
                    end                                        
                    
                    %% Compute graph theory measures
                    if ~isempty(hi_corr_indx)
                       E = [chanpairs(hi_corr_indx,:),amp_corr(hi_corr_indx)];
                    else
                       E = [1,1,0];
                    end

                    % Convert to square matrix
                    C = ones(length(eeg_chanlist))*NaN;
                    C(sub2ind(size(C),E(:,2),E(:,1))) = E(:,3);
                    C(sub2ind(size(C),E(:,1),E(:,2))) = E(:,3);

                    % Clustering coefficient
                    [c,avc,navc]     = conn_network_clustering(C);
                    condn_clustering(:,freq_no) = c;

                    % Efficiency
                    [E_global,E_local,Cost,e_global,e_local,cost] =...
                        conn_network_efficiency(C);
                    condn_globalefficiency(:,freq_no)  = E_global;

                end
            end
            
            

            n_figrows   = length(wave_freqmin)+1;
            for freq_no = 1:length(wave_freqmin)
                %% Open an EEG report figure
                if freq_no == 1
                    figid = figure;
					set(figid, 'visible','off');
                    set(figid, 'units','normalized','outerposition',[0 0 1 1]);
                    subplot(n_figrows,1,1)
                    axis off
                    text(-0.05,1,'Axxonet Brain Research Lab (ABRL)','FontSize',26)
                    text(-0.05,0.35,'ADVANCED Q-EEG REPORT','FontSize',26)

                    text(0.65,0.99,'NAME:','FontSize',16,'FontWeight','bold')
                        text(0.80,0.99,sprintf('%s',subjname),'FontSize',16)
                    text(0.65,0.66,'REC DATE:','FontSize',16,'FontWeight','bold')
                        text(0.80,0.66,sprintf('%s %s',recdate,rectime),'FontSize',16)
                    text(0.65,0.33,'EEG duration:','FontSize',16,'FontWeight','bold')
                        text(0.80,0.33,sprintf('%2.1f secs',sum(epochlength)/EEG.srate),'FontSize',16)
                    text(0.65,0.00,'EEG condition:','FontSize',16,'FontWeight','bold')
                        text(0.80,0.00,sprintf('%s',epochrange_list{epochrange_no}),'FontSize',16)


                    fig_no      = n_figcols + 1;
                end

                %% Identify the freq band
                freqmin = mean(condn_freqmin(:,freq_no),1);
                freqmax = mean(condn_freqmax(:,freq_no),1);
                band_name = '';
                for band_no = 1:size(freq_bands,1)
                    if (freqmin >= freq_bands{band_no,2} &&...
                         freqmin < freq_bands{band_no,3}) ||...
                       (freqmax >= freq_bands{band_no,2} &&...
                         freqmax < freq_bands{band_no,3})
                        if numel(band_name) > 0
                            band_name = [band_name,'-',freq_bands{band_no,1}]; %#ok<AGROW>
                        else
                            band_name = [band_name,freq_bands{band_no,1}]; %#ok<AGROW>
                        end
                    end                      
                end
                condn_freqname{freq_no} = band_name;
                
                
                %% Update Report 
                subplot(n_figrows,n_figcols,(fig_no:fig_no+1));
                    axis off
                    freqname = sprintf('%s, ',condn_freqname{freq_no});
                    freqname(end-1:end) = [];
                    text(-0.3,1.00,freqname,'FontSize',15,'FontWeight','bold');
                    text(-0.3,0.75,'Freq Band:','FontSize',12,'FontWeight','bold','FontName','Calibri')
                        text(0.2,0.75,sprintf('%2.1f-%2.1f Hz',freqmin,freqmax),...
                            'FontWeight','normal','FontSize',12);
                    text(-0.3,0.50,'Amplitude Level:','FontSize',12,'FontWeight','bold','FontName','Calibri')
                        text(0.2,0.50,sprintf('%2.1f (%2.1f-%2.1f) \\muV',...
                            quantile(condn_meanamp(:,freq_no),0.5),...
                            quantile(condn_meanamp(:,freq_no),0.25),...
                            quantile(condn_meanamp(:,freq_no),0.75)),...
                            'FontWeight','normal','FontSize',12);
                    text(-0.3,0.25,'Amplitude Change:','FontSize',12,'FontWeight','bold','FontName','Calibri')
                        text(0.2,0.25,sprintf('%2.1f (%2.1f-%2.1f) %%',...
                            quantile(condn_ampChange(:,freq_no),0.5),...
                            quantile(condn_ampChange(:,freq_no),0.25),...
                            quantile(condn_ampChange(:,freq_no),0.75)),...
                            'FontWeight','normal','FontSize',12);
                    text(-0.3,0.00,'Map transitions:','FontSize',12,'FontWeight','bold','FontName','Calibri')
                        text(0.2,0.00,sprintf('%2.1f /sec',condn_mapTransitions(freq_no)),...
                            'FontWeight','normal','FontSize',12);
                    fig_no = fig_no + 2;
                
                colormap('summer');
                subplot(n_figrows,n_figcols,fig_no);
                %% Amplitude Rank Distribution: average for all epochs
                    accs_plotheadmap((condn_ampMap(:,freq_no)).^2,eeg_chanlist,[],[],'minmax');
                    title('Amplitude distribution');
                    fig_no = fig_no + 1;                                         
                                  
                subplot(n_figrows,n_figcols,fig_no);
                %% Amplitude coherence: average for all epochs
                    conn = condn_conn;
                    conn.connectStrength = conn.connectStrength(:,freq_no);
                    belowthreshold_indx = abs(conn.connectStrength) < 0.65;
                    conn.connectStrength(belowthreshold_indx) = [];
                    conn.chanPairs(belowthreshold_indx,:) = [];
                    accs_plotheadmapconnections(conn, eeg_chanlist,'minmax');
                    title('Coherence');
                    fig_no = fig_no + 1;           
                    
                subplot(n_figrows,n_figcols,fig_no);
                %% Graph theory measures : average for all epochs
                    if ~isempty(belowthreshold_indx)
                       E = [conn.chanPairs,conn.connectStrength];
                    else
                       E = [1,1,0];
                    end
                    % Convert to square matrix
                    C = ones(length(eeg_chanlist))*NaN;
                    C(sub2ind(size(C),E(:,2),E(:,1))) = E(:,3);
                    C(sub2ind(size(C),E(:,1),E(:,2))) = E(:,3);

                    % Clustering coefficient
                    graph_clustering = conn_network_clustering(C);
                    graph_clustering(isnan(graph_clustering)) = 0;
                    condn_clustering(:,freq_no) = graph_clustering;                
                                     
                    accs_plotheadmap(condn_clustering(:,freq_no),eeg_chanlist,[],[],'minmax'); 
                    title('Local Connectivity');
                    fig_no = fig_no + 1;
                    
                subplot(n_figrows,n_figcols,fig_no);
                    
                    % Efficiency
                    graph_globalefficieny = conn_network_efficiency(C);
                    graph_globalefficieny(isnan(graph_globalefficieny)) = 0;
                    condn_globalefficiency(:,freq_no)  = graph_globalefficieny;
                    
                    accs_plotheadmap(condn_globalefficiency(:,freq_no),eeg_chanlist,[],[],'minmax'); 
                    title('Global Connectivity');
                    fig_no = fig_no + 1;
            end
            
            set(figid,'PaperPositionMode','auto')
            print(figid,sprintf('%s_%s_ABRL_qEEG_report',subjname,epochrange_list{epochrange_no}),'-dtiff','-r300')
            
%             set(figid,'PaperPositionMode','auto')
%             set(figid,'PaperUnits','normalized','PaperPosition',[0 0 1.0 1.0]);% Elongate
%             set(figid,'PaperType','a4','PaperOrientation','landscape')
%             saveas(figid,'ABRL_qEEG_report.pdf','pdf');
% 
%             orient(figid,'portrait')
%             print(figid,'ABRL_qEEG_report.pdf','-dpdf','-r300')
        end                    
    catch error
        
        close(file_waitbar);
        % Update error
        sprintf('%s\tError: %s\n',fileName,error.message);
        
        continue
    end
    close(file_waitbar);
end