function [ERP] = accs_createERPLABformat(avgdata,srate,chanlist,timepts,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_createERPLABformat
%    - function to create ERPLAB structure format from data values
% 
% Usage:    
%   ERP = accs_createERPLABformat(avgdata,srate,chanlist,timepts)
%   ERP = accs_createERPLABformat(avgdata,srate,chanlist,timepts,binname,filename,subjcode)
% 
% Inputs:
%   avgdata  = [nchan x nsamples x nbins]
%   srate    = sampling rate
%   chanlist = string array of channel list
%   timepts  = array of time points (in secs)
% 
% Optional Input:
%   binname    = [string]
%   filename   = [string] will save as .erp file with this name
%	subjcode   = [string]
%   binerror   = [nchan x nsamples x nbins]
%
% Outputs:
%   ERP        = [structure] in ERPLAB format
%
% Disclaimer: modified from 'buildERPstruct.m' function of ERPLAB
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Dec 2019; Arun Sasidharan, ABRL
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
[n_chans,n_pnts,n_bins] = size(avgdata);
[chan_loc,~] = accs_generateChanlocs(chanlist);

if nargin >= 5
    binname = varargin{1};    
else
    binname     = repmat({''},1,n_bins);
end

if nargin >= 6
    filename = varargin{2};    
    [filepath,erpname,fileextn]   = fileparts(filename);% Make sure the filename is extracted
    if isempty(filepath) || ~contains(fileextn,'.erp')
        filename        = [erpname,'.erp'];
        filepath        = pwd;
    end
else
    erpname     = [];
    filename    = [];
    filepath    = [];
end

if nargin >= 7
    subjcode    = varargin{3};    
else
    subjcode    = [];
end

if nargin >= 8
    binerror    = varargin{4};    
else
    binerror    = [];
end

%% Create ERP structure
ERP.erpname      = erpname;
ERP.filename     = filename;
ERP.filepath     = filepath;
ERP.workfiles    = [];
ERP.subject      = subjcode;
ERP.nchan        = n_chans;
ERP.nbin         = n_bins;
ERP.pnts         = n_pnts;
ERP.srate        = srate;
ERP.xmin         = timepts(1);      % in secs
ERP.xmax         = timepts(end);    % in secs
ERP.times        = timepts*1000;    % convert to ms
ERP.binerror     = binerror;        % error field
ERP.datatype     = 'ERP';
ERP.chanlocs     = chan_loc;
ERP.ref          = '';
ERP.bindata      = avgdata; % data field
ERP.bindescr     = binname;
ERP.ntrials.accepted  = ones(1,n_bins);  % num of accepted trial per bin for averaging
ERP.ntrials.rejected  = zeros(1,n_bins);  % num of rejected trial per bin for averaging
ERP.ntrials.invalid   = zeros(1,n_bins);  % num of invalid trial per bin for averaging
ERP.ntrials.arflags   = zeros(n_bins,8);  % 8 artefact flags per bin for averaging
ERP.pexcluded    = [];                  % proportion of excluded trials (total)
ERP.history      = [];
ERP.saved        = 'no';
ERP.isfilt       = 0;                   % 1= avg was filtered or smoothed
ERP.EVENTLIST    = [];
ERP.version      = '7.0';
ERP.splinefile   = '';

%% Save as .erp file
if ~isempty(filename)
    save(filename,'ERP','-mat');
end