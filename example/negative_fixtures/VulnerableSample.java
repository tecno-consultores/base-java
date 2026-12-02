package com.qa11x.negative;

import java.io.IOException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;

/**
 * Deliberately vulnerable class to prove SpotBugs + FindSecBugs -exitcode catches SAST violations.
 */
public final class VulnerableSample {

    private VulnerableSample() {
    }

    public static Process unsafeExec(final String userCmd) throws IOException {
        return Runtime.getRuntime().exec(new String[] {"sh", "-c", userCmd});
    }

    public static byte[] weakMd5(final byte[] input) throws NoSuchAlgorithmException {
        return MessageDigest.getInstance("MD5").digest(input);
    }
}
