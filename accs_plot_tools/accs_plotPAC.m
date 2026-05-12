function [figid] = accs_plotPAC(result,chanindx,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_plotPAC
%   - To plot Phase amplitude coupling
% 
% Usage: accs_plotPAC(result,chanindx)
%        [figid]  = accs_plotPAC(result,chanindx,freq4phase,freq4power)
% 
% Inputs:
%       results     = structure with z-scored and observed values of: 
%           PAC:  Regular phase-amplitude cross-frequency coupling (Euler's formula)
%           dPAC: De-biasing phase-amplitude cross-frequency coupling
%           PLV:  Phase locking value
%           MI:   Modulation index (Entropy based)
%           PLC:  Phase clustering vector length [only observed value]
%           [Also, the input parameters line srate, freqs, tfvalues, etc.] 
% 
%       chanindx  = channel number to plot
% 
% Optional Inputs:
%       freq4phase  = lower frequency, whose phase need to be computed
%       freq4power  = higher frequency, whose power envelope need to be computed
% 
% Outputs:
%       figid     = figure handle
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

freqs       = result.freqs;
srate       = result.srate;
tfvalues    = result.tfvalues;
freq4phase  = result.freq4phase;
freq4power  = result.freq4power;
num_iter    = result.num_iter;
n_data      = size(tfvalues,2);
timepts     = (1:n_data)/srate;
obs_amp_probability = result.obs_amp_probability;
phase_edges         = result.phase_edges;

if nargin >=3
    freq4phase = varargin{1};
end
if nargin >=4
    freq4power = varargin{2};
end

% Get frequency indices
[~,freq4phase_indx2] = arrayfun(@(x) min(abs(result.freq4phase-x)),freq4phase);
[~,freq4power_indx2] = arrayfun(@(x) min(abs(result.freq4power-x)),freq4power);
freq4phase = result.freq4phase(freq4phase_indx2);
freq4power = result.freq4power(freq4power_indx2);

[~,freq4phase_indx1] = arrayfun(@(x) min(abs(freqs-x)),freq4phase);
[~,freq4power_indx1] = arrayfun(@(x) min(abs(freqs-x)),freq4power);

if length(freq4phase)>1 || length(freq4power)>1
    plot_option = 2;
else
    plot_option = 1;
end

phase   = squeeze(angle(tfvalues(freq4phase_indx1,:,chanindx)));% Get phase values                 
pwr     = squeeze(abs(tfvalues(freq4power_indx1,:,chanindx)).^2);% Get power values

switch plot_option
    
    case 1 
    %% DETAILED PLOT
    
        figid = figure(gcf);

        %%%%%% Observed %%%%%%
        % plot power and phase
        subplot(231)
        plot(timepts,phase)
        hold on
        plot(timepts,(pwr-mean(pwr))/std(pwr),'r')
        legend({sprintf('%2.1f Hz phase',freq4phase);sprintf('%2.1f Hz power',freq4power)},'Location','NorthEast')
        set(gca,'xlim',[0,timepts(end)],'ylim',[-5,5]);
        axis square
        title('Observed');

        % plot power as a function of phase in polar space
        subplot(232)
        [X,Y] = pol2cart(phase_edges(freq4phase_indx2,1:end-1),obs_amp_probability(:,chanindx,freq4phase_indx2,freq4power_indx2)');
        compass(X,Y)

        % plot histogram of power over phase
        subplot(233)
        bar(phase_edges(freq4phase_indx2,1:end-1),obs_amp_probability(:,chanindx,freq4phase_indx2,freq4power_indx2),'histc');
        set(gca,'xlim',[phase_edges(freq4phase_indx2,1) phase_edges(freq4phase_indx2,end)])
        xlabel([ 'Phase at ' num2str(freq4phase) ' Hz (rad.)' ])
        ylabel([ 'Power at ' num2str(freq4power) ' Hz' ])
        set(gca,'xlim',[-3.5 3.5],'xtick',-pi:pi/2:pi)
        title(sprintf('MI = %2.3f; PAC = %2.3f',...
            result.obs_MI(freq4phase_indx2,freq4power_indx2,chanindx),...
            result.obs_PAC(freq4phase_indx2,freq4power_indx2,chanindx)));
        axis square

        %%%%%% Permuted %%%%%%
        n_hist = round(num_iter/4);
        subplot(245)
        hist(result.permuted_PAC(:,chanindx,freq4phase_indx2,freq4power_indx2),n_hist);hold on;
        plot(result.obs_PAC(freq4phase_indx2,freq4power_indx2,chanindx),0,'or');hold off;
        title(sprintf('PAC = %2.3f; PACz = %2.3f',...
            result.obs_PAC(freq4phase_indx2,freq4power_indx2,chanindx),...
            result.PACz(freq4phase_indx2,freq4power_indx2,chanindx)));

        subplot(246)
        hist(result.permuted_dPAC(:,chanindx,freq4phase_indx2,freq4power_indx2),n_hist);hold on;
        plot(result.obs_dPAC(freq4phase_indx2,freq4power_indx2,chanindx),0,'or');hold off;
        title(sprintf('dPAC = %2.3f; dPACz = %2.3f',...
            result.obs_dPAC(freq4phase_indx2,freq4power_indx2,chanindx),...
            result.dPACz(freq4phase_indx2,freq4power_indx2,chanindx)));

        subplot(247)
        hist(result.permuted_PLV(:,chanindx,freq4phase_indx2,freq4power_indx2),n_hist);hold on;
        plot(result.obs_PLV(freq4phase_indx2,freq4power_indx2,chanindx),0,'or');hold off;
        title(sprintf('PLV = %2.3f; PLVz = %2.3f',...
            result.obs_PLV(freq4phase_indx2,freq4power_indx2,chanindx),...
            result.PLVz(freq4phase_indx2,freq4power_indx2,chanindx)));

        subplot(248)
        hist(log10(result.permuted_MI(:,chanindx,freq4phase_indx2,freq4power_indx2)),n_hist);hold on;
        plot(log10(result.obs_MI(freq4phase_indx2,freq4power_indx2,chanindx)),0,'or');hold off;
        xlabel('log10 transformed')
        title(sprintf('MI = %2.3f; MIz = %2.3f',...
            result.obs_MI(freq4phase_indx2,freq4power_indx2,chanindx),...
            result.MIz(freq4phase_indx2,freq4power_indx2,chanindx)));
    
    case 2    
    %% COMODULOGRAM
    
        figid = figure(gcf);
        
        smoothingfactor = 2;
        fontsize = 12;
        freq4phase_i = linspace(min(freq4phase),max(freq4phase),length(freq4phase)*smoothingfactor);
        freq4power_i = linspace(min(freq4power),max(freq4power),length(freq4power)*smoothingfactor);

        subtightplot(2,2,1,[0.1,0.04]);
        imagesc(freq4power_i,freq4phase_i,interp2(result.PACz(:,:,chanindx),smoothingfactor,'cubic'));
        title('PAC','FontSize',fontsize);
        set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
        xlabel('Freq for Power (Hz)','FontSize',fontsize);
        ylabel('Freq for Phase (Hz)','FontSize',fontsize);

        subtightplot(2,2,2,[0.1,0.04]);
        imagesc(freq4power_i,freq4phase_i,interp2(result.dPACz(:,:,chanindx),smoothingfactor,'cubic'));
        title('dPAC','FontSize',fontsize);
        set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
        xlabel('Freq for Power (Hz)','FontSize',fontsize);
        ylabel('Freq for Phase (Hz)','FontSize',fontsize);

        subtightplot(2,2,3,[0.1,0.04]);
        imagesc(freq4power_i,freq4phase_i,interp2(result.PLVz(:,:,chanindx),smoothingfactor,'cubic'));
        title('PLV','FontSize',fontsize);
        set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
        xlabel('Freq for Power (Hz)','FontSize',fontsize);
        ylabel('Freq for Phase (Hz)','FontSize',fontsize);

        subtightplot(2,2,4,[0.1,0.04]);
        imagesc(freq4power_i,freq4phase_i,interp2(result.MIz(:,:,chanindx),smoothingfactor,'cubic'));
        title('MI','FontSize',fontsize);
        set(gca,'YDir','normal','FontSize',fontsize); colorbar; 
        xlabel('Freq for Power (Hz)','FontSize',fontsize);
        ylabel('Freq for Phase (Hz)','FontSize',fontsize);
        
end