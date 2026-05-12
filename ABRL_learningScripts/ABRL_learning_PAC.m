%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_learning_PAC
%   -   Script that demontrates Phase amplitude coupling 
%   from BESS exported waveform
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

%% Select ASCII (text file) exported from BESS Waveform viewer
[filename, rootDir, ~] = uigetfile({'*.txt'}, ...
      'Select .txt file exported from BESS Waveform viewer', ...
      'MultiSelect', 'off'); 

% Load ASCII (text file) exported from BESS Waveform viewer
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

% Select a random single channel data
channel_data = EEGdata(randi(length(chanlist),1),:);

% Plot the data
accs_plotEEGwaveform(channel_data,srate)


%% Compute Cross-Frequency coupling using wavelet

% Compute wavelet
freqs    = logspace(log10(1),log10(70),50);
timeid = tic;
[tfvalues,freqs] = accs_wavelet(EEGdata,srate,freqs,[3,3]);
toc(timeid);

% Compute PAC
timeid = tic;
freq4phase = (1:4);
freq4power = (12:16);
[result] = accs_PAC_compute2(tfvalues,freqs,srate,freq4phase,freq4power,50,4);
toc(timeid);

chanindx = 1;

% Plot COMODULOGRAM
figure;accs_plotPAC(result,chanindx);

% Plot Detailed plot
figure;accs_plotPAC(result,chanindx,(4),(12.5));


%% Compute Cross-Frequency coupling using EMD

% Compute EMD
freqs    = logspace(log10(1),log10(70),50);
timeid = tic;
[imfs,imf_residualvar,imf_freq,imf_env]  = accs_EMD(EEGdata,10,0.3,200,srate,false);
tfvalues2 = accs_imf2timefreq(imfs,srate,freqs);
toc(timeid);

% Compute PAC
timeid = tic;
freq4phase = (1:4);
freq4power = (12:16);
[result2] = accs_PAC_compute2(tfvalues2,freqs,srate,freq4phase,freq4power,50,4);
toc(timeid);

chanindx = 1;

% Plot COMODULOGRAM
figure;accs_plotPAC(result2,chanindx);

% Plot Detailed plot
figure;accs_plotPAC(result2,chanindx,(4),(12.5));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% Compute Phase-amplitude coupling (Explore the combination)
freq4phase  = (4.5:0.25:5);
freq4power  = (14:16);
PACz    = nan(length(freq4phase),length(freq4power));
dPACz   = nan(length(freq4phase),length(freq4power));
PLVz    = nan(length(freq4phase),length(freq4power));
MIz     = nan(length(freq4phase),length(freq4power));
num_iter    = 200;
plot_option = 0;
for phase_no = 1:length(freq4phase)
    for power_no = 1:length(freq4power)
        result = accs_PAC_compute(channel_data,srate,freq4phase(phase_no),freq4power(power_no),num_iter,plot_option);
        PACz(phase_no,power_no)    = result.PACz;
        dPACz(phase_no,power_no)   = result.dPACz;
        PLVz(phase_no,power_no)    = result.PLVz;
        MIz(phase_no,power_no)     = result.MIz;
    end
end

smoothingfactor = 2;
fontsize = 12;
freq4phase_i = linspace(min(freq4phase),max(freq4phase),length(freq4phase)*smoothingfactor);
freq4power_i = linspace(min(freq4power),max(freq4power),length(freq4power)*smoothingfactor);
figure;

subtightplot(2,2,1,[0.1,0.04]);
imagesc(freq4phase_i,freq4power_i,interp2(PACz,smoothingfactor,'cubic'));
title('PAC','FontSize',fontsize);
set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
xlabel('Freq for Phase (Hz)','FontSize',fontsize);
ylabel('Freq for Power (Hz)','FontSize',fontsize);

subtightplot(2,2,2,[0.1,0.04]);
imagesc(freq4phase_i,freq4power_i,interp2(dPACz,smoothingfactor,'cubic'));
title('dPAC','FontSize',fontsize);
set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
xlabel('Freq for Phase (Hz)','FontSize',fontsize);
ylabel('Freq for Power (Hz)','FontSize',fontsize);

subtightplot(2,2,3,[0.1,0.04]);
imagesc(freq4phase_i,freq4power_i,interp2(PLVz,smoothingfactor,'cubic'));
title('PLV','FontSize',fontsize);
set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
xlabel('Freq for Phase (Hz)','FontSize',fontsize);
ylabel('Freq for Power (Hz)','FontSize',fontsize);

subtightplot(2,2,4,[0.1,0.04]);
imagesc(freq4phase_i,freq4power_i,interp2(MIz,smoothingfactor,'cubic'));
title('MI','FontSize',fontsize);
set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
xlabel('Freq for Phase (Hz)','FontSize',fontsize);
ylabel('Freq for Power (Hz)','FontSize',fontsize);



%% Compute Phase-amplitude coupling (More detailed evaluation)
freq4phase  = (4);
freq4power  = (12.4);
num_iter    = 50;
plot_option = 1;
for phase_no = 1:length(freq4phase)
    for power_no = 1:length(freq4power)
        result = accs_PAC_compute(channel_data,srate,freq4phase(phase_no),freq4power(power_no),num_iter,plot_option);
        haxes = get(gcf,'children');
        drawnow
        if (phase_no*power_no) ~= (length(freq4phase)*length(freq4power))
            pause(0.5)
            for i = 1:length(haxes)
                cla(haxes(i))
            end
        end
    end
end