%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_spindleDetection
%   -   Script that can be called from BESS for automated spindle detection
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Jun 2019; Arun Sasidharan, ABRL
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


close all
clear all
clc
warning off
more off

inputvar = argv();
%% Get inputs
try
    inputvar = argv();% Get input parameters from commandline
catch error1
    inputvar = [];
end

if ~isempty(inputvar) && ~isempty(strcmp(inputvar,'--force-gui'))
  % set files to calibrate
  file_list = inputvar;
else
  % set files to calibrate
  [file_list, rootDir, ~] = uigetfile({'*.edf'}, ...
          'Select .edf file(s) to calibrate', ...
          'MultiSelect', 'on');  
end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end

for file_no = 1:length(file_list) 
	
	% Initiating progress bar
	file_waitbar = waitbar(0,'Starting...','Name',...
		'Spindle detection');
	set(file_waitbar,'Position', [465, 400, 270, 80]) 
	
	fileName = file_list{file_no};
	[fileDir,fileName,fileExt] = fileparts(file_list{file_no});
	fileName = [fileName,fileExt];
	if ~exist('rootDir')
		rootDir = fileDir;
	end
    
	outputfileName = strrep(fileName,'.edf','_ASRcalibration.mat');
    try        	
        
        %% [1] Load the .edf file       
		waitbar(0,file_waitbar,'Loading EDF file');% Updating progress bar
		cd(rootDir)
        [EEG,data, header] = accs_loadEDFtoEEG(fileName);
		orig_chanlist = {EEG.chanlocs.labels};
		num_chans = length(orig_chanlist);
        srate = EEG.srate;
        
        %% [2] Segmentation
        num_timepts = 30*srate;
        segment_starts = [1:num_timepts:EEG.pnts];
        segment_ends = segment_starts + num_timepts - 1;
        segment_starts(segment_ends>EEG.pnts) = [];
        segment_ends(segment_ends>EEG.pnts) = [];
        num_segments = length(segment_starts);
        
        tfvalues = zeros(num_freqs,segment_ends(end),num_chans);
        tf_mean = zeros(num_freqs,num_segments,num_chans);
        tf_sd = zeros(num_freqs,num_segments,num_chans);
        for segment_no = 1:num_segments
            waitbar(segment_no/num_segments,file_waitbar,'Analysing segments');% Updating progress bar
            
            segment_indx = [segment_starts(segment_no):segment_ends(segment_no)];
            EEGdata = double(EEG.data(:,segment_indx));
            

            %% [3] Create wavelets

            % Create wavelets
            freqs = [6,11,13,30];
            timepts = [1/srate:1/srate:size(EEGdata,2)/srate];
            wavelets    = accs_generateWavelets(freqs,srate,num_timepts,[3,10],0);
            [num_freqs,n_wavelet] = size(wavelets);
            half_of_wavelet_size = (n_wavelet-1)/2;

            n_data        = num_timepts;
            n_convolution = n_wavelet + n_data - 1;
            %no_fft_points = pow2(nextpow2(n_convolution));
            no_fft_points = n_convolution;

            % Compute FFT of wavelets
            wavelet_fft = fft(wavelets,no_fft_points,2)';

            % Scale the wavelet amplitude to 1 in freq domain
            wavelet_fft = bsxfun(@rdivide,wavelet_fft,max(wavelet_fft));

            % Compute FFT of data and replicate for each wavelet
            eegfft = fft(EEGdata,no_fft_points,2);

            
            for chan_no = 1:num_chans

                % Replicate FFT of EEG channel for each wavelet
                eegfft_matrix = repmat(eegfft(chan_no,:)',[1,num_freqs]); 

                % Dot product of FFTs (NOTE: this leads to circular convolution and not linear convolution)
                eegconv = ifft(wavelet_fft.*eegfft_matrix);

                % Flipping the order of frequencies
                eegconv = flipud(eegconv);

                % Remove the extra points to get only the linear convolution values
                eegconv = eegconv(1:n_convolution,:);        

                % Remove half-wavelet timepoints on either sides to discard edge artifacts        
                temp_tfvalues = eegconv((half_of_wavelet_size):(n_convolution-half_of_wavelet_size-1),:);
                tfvalues(:,segment_indx,chan_no) = temp_tfvalues';
                
                if segment_no == 1
                    tf_mean(:,segment_no,chan_no) = trimmean(temp_tfvalues,20)';
                    tf_sd(:,segment_no,chan_no)   = 0.7413*iqr(temp_tfvalues)';
                else
                    tf_mean(:,segment_no,chan_no) = (trimmean(temp_tfvalues,20)' + tf_mean(:,segment_no-1,chan_no))/2;
                    tf_sd(:,segment_no,chan_no)   = (0.7413*iqr(temp_tfvalues)' + tf_sd(:,segment_no,chan_no))/2;
                end
            end
        end
        
    catch error
        
        % Update error
        sprintf('%s\tError: %s\n',fileName,error.message);
        
        continue
    end
end
close(file_waitbar)


%% Debugging
segment_no = ceil(1045/30);
chan_no = 2;
segment_indx = [segment_starts(segment_no):segment_ends(segment_no)];
EEGdata = double(EEG.data(:,segment_indx));
timepts = segment_indx/srate;
% threshold1 = abs(tf_mean(:,segment_no,chan_no)) + 10*abs(tf_sd(:,segment_no,chan_no));
% threshold2 = abs(tf_mean(:,segment_no,chan_no)) + 5*abs(tf_sd(:,segment_no,chan_no));
threshold1 = [6,2,2,0.75];
threshold2 = threshold1*0.33;

figure;
subplot(5,1,1);plot(timepts,EEGdata(chan_no,:));ylim([-75,75]);ylabel('Raw');
subplot(5,1,2);plot(timepts,tfvalues(1,segment_indx,chan_no));ylim([-20,20]);ylabel(sprintf('%2.1f Hz',freqs(1)));
    hold on;plot(timepts,repmat(threshold1(1),size(timepts)),'--r');
    hold on;plot(timepts,repmat(threshold2(1),size(timepts)),'--g');
subplot(5,1,3);plot(timepts,tfvalues(2,segment_indx,chan_no));ylim([-10,10]);ylabel(sprintf('%2.1f Hz',freqs(2)));
    hold on;plot(timepts,repmat(threshold1(2),size(timepts)),'--r');
    hold on;plot(timepts,repmat(threshold2(2),size(timepts)),'--g');
subplot(5,1,4);plot(timepts,tfvalues(3,segment_indx,chan_no));ylim([-10,10]);ylabel(sprintf('%2.1f Hz',freqs(3)));
    hold on;plot(timepts,repmat(threshold1(3),size(timepts)),'--r');
    hold on;plot(timepts,repmat(threshold2(3),size(timepts)),'--g');
subplot(5,1,5);plot(timepts,tfvalues(4,segment_indx,chan_no));ylim([-2,2]);ylabel(sprintf('%2.1f Hz',freqs(4)));
    hold on;plot(timepts,repmat(threshold1(4),size(timepts)),'--r');
    hold on;plot(timepts,repmat(threshold2(4),size(timepts)),'--g');
    
x = diff(EEGdata,1,2);
y = diff(tfvalues(1,segment_indx,chan_no),1,2);