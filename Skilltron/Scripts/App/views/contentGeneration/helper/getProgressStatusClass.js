export const getProgressStatusClass = (status) => {
    switch (status) {
        case S.getLocaleText('contentGeneration.progressStatusGenerating'):
            return 'status-generating';
        case S.getLocaleText('contentGeneration.progressStatuGenerationPending'):
            return 'status-generating';
        case S.getLocaleText('contentGeneration.progressStatusConverting'):
            return 'status-converting';
        case S.getLocaleText('contentGeneration.progressStatusConverted'):
            return 'status-converted';
        case S.getLocaleText('contentGeneration.progressStatusFailed'):
            return 'status-failed';
        default:
            return '';
    }
};