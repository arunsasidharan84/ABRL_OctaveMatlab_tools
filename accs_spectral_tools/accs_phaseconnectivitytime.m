function [connvalues] = accs_phaseconnectivitytime(EEGdata,srate,freq,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_phaseconnectivitytime
%   - To perform phase-based connectivity analysis of EEG data over time 
% 
% Usage: [connvalues] = accs_phaseconnectivitytime(EEGdata,srate,freq,chanpairs)
% 
% Inputs:
%       EEGdata   = [nchan x nsamples] OR
%                   [nchan x nsamples x nfreq] complex wavelet transformed data 
%       srate     = sampling rate
%       freq      = frequency(s) to evaluate
%    
% Optional Inputs:
%       chanpairs  = pair of channel numbers for connectivity analysis
%       conntypes  = {'plv','plv_fast','pli','wpli','dwpli','ispc'}       
% 
% Outputs:
%       connvalues = Phase-based connectivity measures
%                       plv     : phase locking value
%                       plv_fast: vectorised version of plv
%                       pli     : phase-lag index
%                       wpli    : weighted phase-lag index
%                       dwpli   : debiased weighted phase-lag index
%                       ispc    : intersite phase clustering
% 
% Disclaimer:
%   This code is modified from the book, titled 
%   "Analyzing Neural Time Series Data" (MIT Press)
% 
%   PAC index is based on: [Canolty et al., 2006] & [Cohen, 2014 - Chapter 30]
%   Modulation index (MI) is based on: [Tort et al., 2010]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 2014 Mike X Cohen (mikexcohen@gmail.com)
% 
% Modified author: Apr 2021; Arun 
% 
% Copyright (C) 2014 Mike X Cohen (mikexcohen@gmail.com)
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
if nargin < 3
    help accs_wavelet
    error('Not enough inputs. See help file.');
end

% If complex time freuqency values already provided, then skip wavelet
% analysis
if ~isreal(EEGdata(1)) && length(size(EEGdata)) == 3
    conv_sig = EEGdata;
    [~,ndata,nchans] = size(EEGdata);
else
    [nchans,ndata,~] = size(EEGdata);
    conv_sig = accs_wavelet(EEGdata,srate,freq);
end


nfreq = length(freq);
if nargin >= 4 && ~isempty(varargin{1})
    chanpairs = varargin{1};
else
    chanpairs = fliplr(fullfact([nchans,nchans]));
end
nchanpairs = size(chanpairs,1);
if nargin >= 5 && ~isempty(varargin{2})
    conntypes = varargin{2};
else
    conntypes = {'pli','wpli','dwpli','ispc'};
end

plv         = zeros(nchanpairs,nfreq);
plv_fast    = zeros(nchanpairs,nfreq);
ispc        = zeros(nchanpairs,nfreq);
pli         = zeros(nchanpairs,nfreq);
wpli        = zeros(nchanpairs,nfreq);
dwpli       = zeros(nchanpairs,nfreq);


%fprintf('Connectivity analysis ');
for freq_no = 1:nfreq
    if any(strcmpi(conntypes,'plv_fast'))
        ndat = conv_sig(freq_no,:,:) ./ abs(conv_sig(freq_no,:,:));
        plv_temp = abs(squeeze(ndat)' * squeeze(ndat)) / ndata;
        plv_fast(:,freq_no) = plv_temp(sub2ind([nchans,nchans],chanpairs(:,1),chanpairs(:,2)));
%         continue
    end

    for pair_no = 1:size(chanpairs,1)
        
        sig1 = conv_sig(freq_no,:,chanpairs(pair_no,1));
        sig2 = conv_sig(freq_no,:,chanpairs(pair_no,2));
        
        % cross-spectral density
        cdd = sig1 .* conj(sig2);
        
        % take imaginary part of signal
        cdi = imag(cdd);
        
        if any(strcmpi(conntypes,'plv'))
            % Phase Locking Value (PLV, (Lachaux et al 1999)), sometimes called mean phase coherence (MPC) (Mormann et al 2000).
            plv(pair_no,freq_no) = abs(sum(exp(1i*(angle(sig1) - angle(sig2))), 2))/ndata;  
        end
%         if any(strcmpi(conntypes,'ciplv'))
%             (imag(cdd)/ndata) ./ sqrt(1 + eps - (real(cdd)/ndata) .* conj(real(cdd)/ndata))
%         end
        if any(strcmpi(conntypes,'ispc'))
            % ISPC
            ispc(pair_no,freq_no) = abs(mean(exp(1i*angle(cdd)),2));    
        end
        
        if any(strcmpi(conntypes,'pli'))
            % phase-lag index
            pli(pair_no,freq_no)  = abs(mean(sign(imag(cdd)),2));
        end
        
        if any(strcmpi(conntypes,'wpli'))
            % weighted phase-lag index (eq. 8 in Vink et al. NeuroImage 2011)
            wpli(pair_no,freq_no) = abs(mean(abs(cdi).*sign(cdi) ,2))./mean(abs(cdi),2);
        end
        
        if any(strcmpi(conntypes,'dwpli'))
            % debiased weighted phase-lag index (shortcut, as implemented in fieldtrip)
            imagsum         = sum(cdi,2);
            imagsumW        = sum(abs(cdi),2);
            debiasfactor    = sum(cdi.^2,2);
            dwpli(pair_no,freq_no)  = (imagsum.^2 - debiasfactor)./(imagsumW.^2 - debiasfactor);
        end
        
    %     fprintf('.');
    end
    %fprintf('\n');
end
connvalues = struct();
if any(strcmpi(conntypes,'plv'))
    connvalues.plv  = plv;
end
if any(strcmpi(conntypes,'plv_fast'))
    connvalues.plv_fast  = plv_fast;
end
if any(strcmpi(conntypes,'ispc'))
    connvalues.ispc  = ispc;
end
if any(strcmpi(conntypes,'pli'))
    connvalues.pli   = pli;
end
if any(strcmpi(conntypes,'wpli'))
    connvalues.wpli  = wpli;
end
if any(strcmpi(conntypes,'dwpli'))
    connvalues.dwpli = dwpli;
end

